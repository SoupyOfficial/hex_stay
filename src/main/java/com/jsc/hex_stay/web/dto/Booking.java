package com.jsc.hex_stay.web.dto;

import java.time.LocalDate;
import java.util.UUID;

public record Booking(
        UUID id,
        UUID hotelId,
        UUID roomId,
        UUID ratePlanId,
        LocalDate checkIn,
        LocalDate checkOut,
        BookingStatus status,
        Double totalAmount,
        String currency,
        Long version
) {}
