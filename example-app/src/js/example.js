import { Braintree } from 'capacitor-braintree';

export default class BraintreeExample {
  constructor() {
    this.initializePlugin();
  }

  async initializePlugin() {
    try {
      // Initialize with a test client token
      // In production, you would get this from your server
      await Braintree.initialize('sandbox_test_token_here');
      console.log('Braintree initialized successfully');
    } catch (error) {
      console.error('Failed to initialize Braintree:', error);
    }
  }

  async checkPaymentAvailability() {
    try {
      const canMakePayments = await Braintree.canMakePayments(false);
      console.log('Can make payments:', canMakePayments);
      return canMakePayments;
    } catch (error) {
      console.error('Error checking payment availability:', error);
      return false;
    }
  }

  async setupApplePay() {
    try {
      await Braintree.setupApplePay({
        merchantId: 'merchant.com.example',
        currency: 'USD',
        country: 'US',
        cardTypes: ['visa', 'mastercard', 'amex']
      });
      console.log('Apple Pay setup successful');
    } catch (error) {
      console.error('Apple Pay setup failed:', error);
    }
  }

  async launchGooglePay() {
    try {
      const result = await Braintree.launchGooglePay({
        amount: '10.00',
        currency: 'USD',
        environment: 'TEST',
        requiredShippingContactFields: ['emailAddress', 'phoneNumber'],
        cardTypes: ['VISA', 'MASTERCARD']
      });

      if (!result.userCancelled) {
        console.log('Google Pay payment successful:', result.nonce);
        console.log('Device data:', result.deviceData);

        // Log contact information if available
        if (result.emailAddress) {
          console.log('Customer email:', result.emailAddress);
        }
        if (result.name) {
          console.log('Customer name:', result.name);
        }
        if (result.phoneNumber) {
          console.log('Customer phone:', result.phoneNumber);
        }

        return result;
      } else {
        console.log('Google Pay payment cancelled by user');
        return null;
      }
    } catch (error) {
      console.error('Google Pay payment failed:', error);
      return null;
    }
  }

  async presentApplePay() {
    try {
      const result = await Braintree.presentDropInPaymentUI({
        amount: '10.00',
        primaryDescription: 'Example Order',
        requiredShippingContactFields: ['emailAddress', 'phoneNumber']
      });

      if (!result.userCancelled) {
        console.log('Apple Pay payment successful:', result.nonce);
        console.log('Device data:', result.deviceData);

        // Log contact information if available
        if (result.emailAddress) {
          console.log('Customer email:', result.emailAddress);
        }
        if (result.name) {
          console.log('Customer name:', result.name);
        }
        if (result.phoneNumber) {
          console.log('Customer phone:', result.phoneNumber);
        }

        return result;
      } else {
        console.log('Apple Pay payment cancelled by user');
        return null;
      }
    } catch (error) {
      console.error('Apple Pay payment failed:', error);
      return null;
    }
  }

  async verifyCard(nonce) {
    try {
      const result = await Braintree.verifyCard({
        amount: '10.00',
        nonce: nonce,
        email: 'customer@example.com',
        billingAddress: {
          givenName: 'John',
          surname: 'Doe',
          phoneNumber: '+1234567890',
          countryCodeAlpha2: 'US'
        }
      });

      console.log('Card verification successful:', result.nonce);
      console.log('Device data:', result.deviceData);
      return result;
    } catch (error) {
      console.error('Card verification failed:', error);
      return null;
    }
  }

  // Example of a complete payment flow
  async processPayment(amount = '10.00') {
    console.log('Starting payment process...');

    // Check if payments are available
    const canPay = await this.checkPaymentAvailability();
    if (!canPay) {
      console.log('Payments not available on this device');
      return null;
    }

    // Detect platform and use appropriate payment method
    if (window.Capacitor.getPlatform() === 'ios') {
      // Setup Apple Pay first
      await this.setupApplePay();

      // Present Apple Pay
      const result = await this.presentApplePay();
      if (result) {
        // Optionally verify the card with 3D Secure
        return await this.verifyCard(result.nonce);
      }
    } else if (window.Capacitor.getPlatform() === 'android') {
      // Launch Google Pay
      const result = await this.launchGooglePay();
      return result;
    }

    return null;
  }
}
