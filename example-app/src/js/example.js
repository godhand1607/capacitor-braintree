import { Braintree } from 'capacitor-braintree';

window.testEcho = () => {
    const inputValue = document.getElementById("echoInput").value;
    Braintree.echo({ value: inputValue })
}
