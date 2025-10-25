package com.jsc.hex_stay.web;

import java.nio.charset.StandardCharsets;
import java.util.UUID;

import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping(path = "/ical")
public class IcalController {

    @PostMapping(path = "/{hotelId}/import", consumes = "text/calendar")
    public ResponseEntity<Void> importIcal(@PathVariable UUID hotelId, @RequestBody String ics) {
        // TODO: Schedule iCal import job
        return ResponseEntity.accepted().build();
    }

    @GetMapping(path = "/{hotelId}/export", produces = "text/calendar")
    public ResponseEntity<String> exportIcal(@PathVariable UUID hotelId, @RequestParam(name = "scope", defaultValue = "all") String scope) {
        // TODO: Generate ICS from bookings/blocks
        String ics = "BEGIN:VCALENDAR\nVERSION:2.0\nPRODID:-//HexStay//EN\nEND:VCALENDAR\n";
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_TYPE, MediaType.parseMediaType("text/calendar").toString() + "; charset=" + StandardCharsets.UTF_8)
                .body(ics);
    }
}
