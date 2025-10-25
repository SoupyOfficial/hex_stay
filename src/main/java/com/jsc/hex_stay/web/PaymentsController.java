package com.jsc.hex_stay.web;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.jsc.hex_stay.web.dto.PaymentIntentRequest;
import com.jsc.hex_stay.web.dto.PaymentIntentResponse;

import jakarta.validation.Valid;

@RestController
@RequestMapping(path = "/payments")
public class PaymentsController {

    @PostMapping(path = "/intent")
    public ResponseEntity<PaymentIntentResponse> createIntent(
            @RequestHeader(name = "Idempotency-Key", required = true) String idempotencyKey,
            @Valid @RequestBody PaymentIntentRequest request
    ) {
        // TODO: Implement Stripe PI create
        var response = new PaymentIntentResponse("pi_placeholder", "client_secret_placeholder");
        return ResponseEntity.ok(response);
    }
}
