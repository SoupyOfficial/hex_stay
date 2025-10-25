package com.jsc.hex_stay.web.dto;

public record PaymentIntentResponse(
        String paymentIntentId,
        String clientSecret
) {}
