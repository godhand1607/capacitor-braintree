package com.getcapacitor.plugin.braintree;

import android.content.Context;
import android.util.Log;

import com.getcapacitor.JSObject;
import com.getcapacitor.Logger;
import com.getcapacitor.PluginCall;

import org.json.JSONArray;
import org.json.JSONException;

import com.braintreepayments.api.core.PaymentMethodNonce;
import com.braintreepayments.api.datacollector.DataCollector;
import com.braintreepayments.api.datacollector.DataCollectorRequest;
import com.braintreepayments.api.datacollector.DataCollectorResult;
import com.braintreepayments.api.googlepay.GooglePayBillingAddressFormat;
import com.braintreepayments.api.googlepay.GooglePayCardNonce;
import com.braintreepayments.api.googlepay.GooglePayClient;
import com.braintreepayments.api.googlepay.GooglePayLauncher;
import com.braintreepayments.api.googlepay.GooglePayPaymentAuthRequest;
import com.braintreepayments.api.googlepay.GooglePayRequest;
import com.braintreepayments.api.googlepay.GooglePayResult;
import com.braintreepayments.api.googlepay.GooglePayTotalPriceStatus;

public class Braintree {

    private static final String TAG = "BraintreePlugin";

    private PluginCall currentCall = null;
    private String deviceDataCollector = null;
    private String temporaryToken = "DUMMY";

    private Context context;
    private GooglePayClient googlePayClient;
    private DataCollector dataCollector;
    private GooglePayLauncher googlePayLauncher;

    public void initialize(PluginCall call, String token) {
        if (token == null || token.isEmpty()) {
            call.reject("A token is required.");
            return;
        }

        temporaryToken = token;
        call.resolve();
    }

    public void canMakePayments(PluginCall call, boolean requireExistingPaymentMethods) {
        if (googlePayClient == null) {
            call.resolve(new JSObject().put("value", false));
            return;
        }

        // In v5, we check Google Pay availability using isReadyToPay
        // Note: setExistingPaymentMethodRequired is deprecated in v5
        // The existing payment method requirement is now handled differently

        googlePayClient.isReadyToPay(context, (isReadyToPay) -> {
//            assert isReadyToPay != null;

            JSObject ret = new JSObject()
                .put("value",  isReadyToPay.toString().equals("ReadyToPay"));

            call.resolve(ret);
        });
    }

    public void launchGooglePay(
        PluginCall call,
        String amount,
        String currency,
        String environment,
        JSONArray requiredContactFields,
        JSONArray cardTypes
    ) {

        currentCall = call;

        try {
            GooglePayRequest googlePayRequest = new GooglePayRequest(
                currency,
                amount,
                GooglePayTotalPriceStatus.TOTAL_PRICE_STATUS_FINAL,
                hasElement(requiredContactFields, "emailAddress"),
                hasElement(requiredContactFields, "phoneNumber"),
                true,
                GooglePayBillingAddressFormat.FULL,
                false,
                null,
                false,
                false,
                null,
                null,
                null,
                true
            );

            JSONArray authMethods = new JSONArray();
            authMethods.put("PAN_ONLY");
            authMethods.put("CRYPTOGRAM_3DS");

            googlePayRequest.setEnvironment(environment);
            googlePayRequest.setAllowedCardNetworks("CARD", cardTypes);
            googlePayRequest.setAllowedAuthMethods("CARD", authMethods);

            collectDeviceData();

            // Use the new v5 flow
            googlePayClient.createPaymentAuthRequest(googlePayRequest, (paymentAuthRequest) -> {
                if (paymentAuthRequest instanceof GooglePayPaymentAuthRequest.ReadyToLaunch) {
                    googlePayLauncher.launch((GooglePayPaymentAuthRequest.ReadyToLaunch) paymentAuthRequest);
                } else if (paymentAuthRequest instanceof GooglePayPaymentAuthRequest.Failure failure) {
                    call.reject("Google Pay request failed: " + failure.getError().getMessage());
                    currentCall = null;
                }
            });

        } catch (JSONException e) {
            call.reject("Error setting Google Pay options: " + e.getMessage());
            currentCall = null;
            return;
        }
    }

    private void collectDeviceData() {
        if (dataCollector != null) {
            DataCollectorRequest request = new DataCollectorRequest(false);
            dataCollector.collectDeviceData(context, request, (result) -> {
                if (result instanceof DataCollectorResult.Success) {
                    deviceDataCollector = ((DataCollectorResult.Success) result).getDeviceData();
                } else {
                    Log.e(TAG, "Error collecting device data");
                    deviceDataCollector = null;
                }
            });
        }
    }

    private boolean hasElement(JSONArray requiredContactFields, String key) throws JSONException {
        for (int i = 0; i < requiredContactFields.length(); i++) {
            boolean isMatch = requiredContactFields.getString(i).equals(key);
            if (isMatch) {
                return true;
            }
        }
        return false;
    }

    public void setupClients(Context context, GooglePayClient googlePayClient, DataCollector dataCollector, GooglePayLauncher googlePayLauncher) {
        this.context = context;
        this.googlePayClient = googlePayClient;
        this.dataCollector = dataCollector;
        this.googlePayLauncher = googlePayLauncher;
    }

    public void onGooglePayResult(GooglePayResult result) {
        if (result instanceof GooglePayResult.Success success) {
            PaymentMethodNonce paymentMethodNonce = success.getNonce();

            Log.i(TAG, "onGooglePaySuccess: paymentMethodNonce = " + paymentMethodNonce.getString());

            JSObject ret = new JSObject()
                .put("userCancelled", false)
                .put("nonce", paymentMethodNonce.getString())
                .put("deviceData", deviceDataCollector);

            if (paymentMethodNonce instanceof GooglePayCardNonce googlePayCardNonce) {
                ret.put("emailAddress", googlePayCardNonce.getEmail());
                ret.put("name",  googlePayCardNonce.getBillingAddress().getRecipientName());
                ret.put("phoneNumber", googlePayCardNonce.getBillingAddress().getPhoneNumber());
            }

            if (currentCall != null) {
                currentCall.resolve(ret);
                currentCall = null;
            }
        } else if (result instanceof GooglePayResult.Cancel) {
            Log.i(TAG, "onUserCancellation");

            JSObject ret = new JSObject()
                .put("userCancelled", true);

            if (currentCall != null) {
                currentCall.resolve(ret);
                currentCall = null;
            }
        } else if (result instanceof GooglePayResult.Failure failure) {

            Log.e(TAG, "onGooglePayFailure: " + failure.getError().getMessage());

            if (currentCall != null) {
                currentCall.reject("onGooglePayFailure: " + failure.getError().getMessage());
                currentCall = null;
            }
        }
    }

    public String getTemporaryToken() {
        return temporaryToken;
    }
}
