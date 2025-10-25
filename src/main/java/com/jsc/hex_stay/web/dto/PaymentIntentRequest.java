package com.jsc.hex_stay.web.dto;

import java.util.UUID;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record PaymentIntentRequest(
        @NotNull UUID bookingId,
        @NotNull Double amount,
        @NotBlank String currency
) {}
