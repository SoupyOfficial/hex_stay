package com.jsc.hex_stay.web.dto;

import java.time.LocalDate;
import java.util.UUID;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record BookingCreateRequest(
        @NotNull UUID hotelId,
        @NotNull UUID roomId,
        @NotNull UUID ratePlanId,
        @NotNull LocalDate checkIn,
        @NotNull LocalDate checkOut,
        @NotBlank String currency,
        @Valid @NotNull Customer customer
) {
    public record Customer(
            UUID id,
            @Email @NotBlank String email,
            @NotBlank String name,
            String phone
    ) {}
}
