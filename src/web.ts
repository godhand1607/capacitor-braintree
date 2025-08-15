import type {
    BraintreePlugin,
    LaunchGooglePayOptions,
    VerifyCardOptions,
    CanMakePaymentsResult,
    PaymentResult,
    VerifyCardResult,
    CanMakePaymentsOptions,
    InitializeOptions,
    SetupApplePayOptions,
    LaunchApplePayOptions
} from './definitions';

export class BraintreeWeb implements BraintreePlugin {
  async initialize(_options: InitializeOptions): Promise<void> {
    throw new Error('Braintree is not supported on web platform');
  }

  async canMakePayments(_options: CanMakePaymentsOptions): Promise<CanMakePaymentsResult> {
    throw new Error('Braintree is not supported on web platform');
  }

  async setupApplePay(_options: SetupApplePayOptions): Promise<void> {
    throw new Error('Braintree is not supported on web platform');
  }

  async launchApplePay(_options: LaunchApplePayOptions): Promise<PaymentResult> {
    throw new Error('Braintree is not supported on web platform');
  }

  async launchGooglePay(_options: LaunchGooglePayOptions): Promise<PaymentResult> {
    throw new Error('Braintree is not supported on web platform');
  }

  async verifyCard(_options: VerifyCardOptions): Promise<VerifyCardResult> {
    throw new Error('Braintree is not supported on web platform');
  }
}
