package converter

// CelsiusToFahrenheit converts degrees Celsius to Fahrenheit.
// Formula: F = C*9/5 + 32
func CelsiusToFahrenheit(c float64) float64 {
	return c*9/5 + 32
}

// FahrenheitToCelsius converts degrees Fahrenheit to Celsius.
// Formula: C = (F - 32) * 5/9
func FahrenheitToCelsius(f float64) float64 {
	return (f - 32) * 5 / 9
}
