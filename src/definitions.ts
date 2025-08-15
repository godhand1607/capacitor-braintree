export interface BraintreePlugin {
  initialize(options: InitializeOptions): Promise<void>;
  canMakePayments(options: CanMakePaymentsOptions): Promise<CanMakePaymentsResult>;
  setupApplePay(options: SetupApplePayOptions): Promise<void>;
  launchApplePay(options: LaunchApplePayOptions): Promise<PaymentResult>;
  launchGooglePay(options: LaunchGooglePayOptions): Promise<PaymentResult>;
  verifyCard(options: VerifyCardOptions): Promise<VerifyCardResult>;
}

export interface InitializeOptions {
  token: string;
}

export interface CanMakePaymentsOptions {
  requireExistingPaymentMethods: boolean;
}

export interface SetupApplePayOptions {
  merchantId: string;
  currency: string;
  country: string;
  cardTypes: string[];
}

export interface LaunchApplePayOptions {
  amount: string;
  primaryDescription?: string;
  requiredShippingContactFields?: string[];
}

export interface LaunchGooglePayOptions {
  amount: string;
  currency: string;
  environment: string;
  requiredShippingContactFields?: string[];
  cardTypes: string[];
}

export interface VerifyCardOptions {
  amount: string;
  nonce: string;
  email: string;
  billingAddress: {
    givenName: string;
    surname: string;
    phoneNumber: string;
    countryCodeAlpha2: string;
  };
}

export interface CanMakePaymentsResult {
  value: boolean;
}

export interface PaymentResult {
  userCancelled: boolean;
  nonce?: string;
  deviceData?: string;
  emailAddress?: string;
  name?: string;
  phoneNumber?: string;
  card?: {
    lastTwo: string;
    network: string;
  };
  applePayCard?: any;
  type?: string;
}

export interface VerifyCardResult {
  nonce: string;
  deviceData: string;
  error?: string;
}
