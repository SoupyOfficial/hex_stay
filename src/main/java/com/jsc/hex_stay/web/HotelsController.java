package com.jsc.hex_stay.web;

import java.time.LocalDate;
import java.util.Collections;
import java.util.List;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.jsc.hex_stay.web.dto.CalendarDay;

@RestController
@RequestMapping(path = "/hotels")
public class HotelsController {

    public record CalendarResponse(UUID hotelId, List<CalendarDay> days) {}

    @GetMapping(path = "/{id}/calendar")
    public ResponseEntity<CalendarResponse> calendar(
            @PathVariable("id") UUID hotelId,
            @RequestParam("from") @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
            @RequestParam("to") @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to
    ) {
        // TODO: Implement real availability computation
        var response = new CalendarResponse(hotelId, Collections.emptyList());
        return ResponseEntity.ok(response);
    }
}
