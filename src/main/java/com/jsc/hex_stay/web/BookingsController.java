package com.jsc.hex_stay.web;

import java.net.URI;
import java.time.LocalDate;
import java.util.UUID;

import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.jsc.hex_stay.web.dto.Booking;
import com.jsc.hex_stay.web.dto.BookingCreateRequest;
import com.jsc.hex_stay.web.dto.BookingCreateResponse;
import com.jsc.hex_stay.web.dto.BookingStatus;

import jakarta.validation.Valid;

@RestController
@RequestMapping(path = "/bookings", produces = MediaType.APPLICATION_JSON_VALUE)
public class BookingsController {

    record ConfirmRequest(String paymentIntentId) {}

    @PostMapping
    public ResponseEntity<BookingCreateResponse> create(
            @RequestHeader(name = "Idempotency-Key", required = true) String idempotencyKey,
            @Valid @RequestBody BookingCreateRequest request
    ) {
        // TODO: Implement real quote + HOLD + PI create
        UUID bookingId = UUID.randomUUID();
        BookingCreateResponse body = new BookingCreateResponse(
                bookingId,
                BookingStatus.HOLD,
                0.0,
                request.currency(),
                "pi_client_secret_placeholder"
        );
        HttpHeaders headers = new HttpHeaders();
        headers.add("Idempotent-Replay", "false");
        return ResponseEntity.created(URI.create("/bookings/" + bookingId)).headers(headers).body(body);
    }

    @PostMapping(path = "/{id}/confirm")
    public ResponseEntity<Booking> confirm(
            @PathVariable("id") UUID id,
            @Valid @RequestBody ConfirmRequest confirm
    ) {
        // TODO: Verify PI and transition to CONFIRMED
        Booking booking = new Booking(id, UUID.randomUUID(), UUID.randomUUID(), UUID.randomUUID(),
                LocalDate.now(), LocalDate.now().plusDays(1), BookingStatus.CONFIRMED, 0.0, "USD", 0L);
        return ResponseEntity.ok(booking);
    }
}
