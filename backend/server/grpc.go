package server

import (
	"context"

	"tempconv/converter"
	"tempconv/proto"
)

// server implements tempconv.TempConvService.
type server struct {
	proto.UnimplementedTempConvServiceServer
}

// New returns a new TempConvService gRPC server.
func New() proto.TempConvServiceServer {
	return &server{}
}

// CelsiusToFahrenheit converts Celsius to Fahrenheit via gRPC.
func (s *server) CelsiusToFahrenheit(ctx context.Context, req *proto.CelsiusRequest) (*proto.FahrenheitReply, error) {
	f := converter.CelsiusToFahrenheit(req.GetValue())
	return &proto.FahrenheitReply{Value: f}, nil
}

// FahrenheitToCelsius converts Fahrenheit to Celsius via gRPC.
func (s *server) FahrenheitToCelsius(ctx context.Context, req *proto.FahrenheitRequest) (*proto.CelsiusReply, error) {
	c := converter.FahrenheitToCelsius(req.GetValue())
	return &proto.CelsiusReply{Value: c}, nil
}
