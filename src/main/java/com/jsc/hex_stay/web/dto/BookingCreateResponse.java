package com.jsc.hex_stay.web.dto;

import java.util.UUID;

public record BookingCreateResponse(
        UUID bookingId,
        BookingStatus status,
        Double amount,
        String currency,
        String clientSecret
) {}
