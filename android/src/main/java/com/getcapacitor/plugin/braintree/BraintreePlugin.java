package com.getcapacitor.plugin.braintree;

import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

import org.json.JSONArray;

import com.braintreepayments.api.datacollector.DataCollector;
import com.braintreepayments.api.googlepay.GooglePayClient;
import com.braintreepayments.api.googlepay.GooglePayLauncher;

@CapacitorPlugin(name = "Braintree")
public class BraintreePlugin extends Plugin {

    private final Braintree implementation = new Braintree();
    private GooglePayClient googlePayClient;
    private DataCollector dataCollector;
    private GooglePayLauncher googlePayLauncher;

    @Override
    public void load() {
        super.load();

        // Initialize Braintree clients using v5 direct initialization
        String token = implementation.getTemporaryToken();
        if (token != null) {

            googlePayClient = new GooglePayClient(getContext(), token);
            dataCollector = new DataCollector(getContext(), token);

            // GooglePayLauncher must be initialized in load() for Capacitor
            googlePayLauncher = new GooglePayLauncher(getActivity(), (paymentAuthResult) -> {
                googlePayClient.tokenize(paymentAuthResult, (googlePayResult) -> {
                    // Handle the result in the main thread
                    getActivity().runOnUiThread(() -> {
                        implementation.onGooglePayResult(googlePayResult);
                    });
                });
            });
        }

        implementation.setupClients(
                getContext(),
                googlePayClient,
                dataCollector,
                googlePayLauncher
        );
    }

    @PluginMethod
    public void initialize(PluginCall call) {
        String token = call.getString("token");
        implementation.initialize(call, token);

        // Re-initialize clients with the new token
        if (token != null) {
            googlePayClient = new GooglePayClient(getContext(), token);
            dataCollector = new DataCollector(getContext(), token);

            // Re-create GooglePayLauncher with new token
            // To avoid registering the GooglePayLauncher while the Activity is already RESUMED,
            // use the Application context instead of the Activity as the LifecycleOwner.
            // googlePayLauncher = new GooglePayLauncher(getContext(), (paymentAuthResult) -> {
            //     googlePayClient.tokenize(paymentAuthResult, (googlePayResult) -> {
            //         // Handle the result in the main thread
            //         getActivity().runOnUiThread(() -> {
            //             implementation.onGooglePayResult(googlePayResult);
            //         });
            //     });
            // });

            implementation.setupClients(getContext(), googlePayClient, dataCollector, googlePayLauncher);
        }
    }

    @PluginMethod
    public void canMakePayments(PluginCall call) {
        boolean requireExistingPaymentMethods = call.getBoolean("requireExistingPaymentMethods", false);
        implementation.canMakePayments(call, requireExistingPaymentMethods);
    }

    @PluginMethod
    public void setupApplePay(PluginCall call) {
        // Apple Pay is iOS only, so we'll reject on Android
        call.reject("Apple Pay is not supported on Android");
    }

    @PluginMethod
    public void launchApplePay(PluginCall call) {
        // Apple Pay is iOS only, so we'll reject on Android
        call.reject("Apple Pay is not implemented in this version");
    }

    @PluginMethod
    public void launchGooglePay(PluginCall call) {
        String amount = call.getString("amount");
        String currency = call.getString("currency");
        String environment = call.getString("environment", "TEST");

        JSONArray requiredContactFields = call.getArray("requiredShippingContactFields");
        if (requiredContactFields == null) {
            requiredContactFields = new JSONArray();
        }

        JSONArray cardTypes = call.getArray("cardTypes");
        if (cardTypes == null) {
            cardTypes = new JSONArray();
            cardTypes.put("VISA");
            cardTypes.put("MASTERCARD");
        }

        implementation.launchGooglePay(call, amount, currency, environment, requiredContactFields, cardTypes);
    }

    @PluginMethod
    public void verifyCard(PluginCall call) {
        // 3D Secure verification is not implemented in this version
        call.reject("3D Secure verification is not implemented in this version");
    }
}
