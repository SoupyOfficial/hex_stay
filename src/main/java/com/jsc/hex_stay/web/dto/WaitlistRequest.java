package com.jsc.hex_stay.web.dto;

import java.time.LocalDate;
import java.util.UUID;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record WaitlistRequest(
        @NotNull UUID hotelId,
        @NotNull UUID roomTypeId,
        @NotNull LocalDate fromDate,
        @NotNull LocalDate toDate,
        @Min(1) int partySize,
        @Email @NotBlank String email
) {}
