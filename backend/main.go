package main

import (
	"encoding/json"
	"log"
	"net"
	"net/http"
	"strconv"

	"google.golang.org/grpc"
	"google.golang.org/grpc/reflection"
	"tempconv/converter"
	"tempconv/proto"
	"tempconv/server"
)

func main() {
	// gRPC server (Protocol Buffers)
	lis, err := net.Listen("tcp", ":50051")
	if err != nil {
		log.Fatalf("grpc listen: %v", err)
	}
	grpcServer := grpc.NewServer()
	proto.RegisterTempConvServiceServer(grpcServer, server.New())
	reflection.Register(grpcServer)
	go func() {
		log.Println("gRPC TempConvService listening on :50051")
		if err := grpcServer.Serve(lis); err != nil {
			log.Fatalf("grpc serve: %v", err)
		}
	}()

	// HTTP server (REST for web frontend)
	mux := http.NewServeMux()
	mux.HandleFunc("/health", healthHandler)
	mux.HandleFunc("/convert/c-to-f", cToFHandler)
	mux.HandleFunc("/convert/f-to-c", fToCHandler)
	handler := cors(mux)
	log.Println("HTTP API listening on :8080")
    log.Fatal(http.ListenAndServe(":8080", handler))

}

// cors wraps a handler to add CORS headers for web frontends.
func cors(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]string{"status": "ok"})
}

func cToFHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet && r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}
	cStr := r.URL.Query().Get("c")
	if cStr == "" {
		http.Error(w, `missing query parameter "c" (Celsius value)`, http.StatusBadRequest)
		return
	}
	c, err := strconv.ParseFloat(cStr, 64)
	if err != nil {
		http.Error(w, "invalid number for c", http.StatusBadRequest)
		return
	}
	f := converter.CelsiusToFahrenheit(c)
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]float64{"celsius": c, "fahrenheit": f})
}

func fToCHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet && r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}
	fStr := r.URL.Query().Get("f")
	if fStr == "" {
		http.Error(w, `missing query parameter "f" (Fahrenheit value)`, http.StatusBadRequest)
		return
	}
	f, err := strconv.ParseFloat(fStr, 64)
	if err != nil {
		http.Error(w, "invalid number for f", http.StatusBadRequest)
		return
	}
	c := converter.FahrenheitToCelsius(f)
	w.Header().Set("Content-Type", "application/json")
	json.NewEncoder(w).Encode(map[string]float64{"fahrenheit": f, "celsius": c})
}
