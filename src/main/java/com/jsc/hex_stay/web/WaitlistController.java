package com.jsc.hex_stay.web;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.jsc.hex_stay.web.dto.WaitlistRequest;

import jakarta.validation.Valid;

@RestController
@RequestMapping(path = "/waitlist")
public class WaitlistController {

    @PostMapping
    public ResponseEntity<Void> add(@Valid @RequestBody WaitlistRequest request) {
        // TODO: Persist to waitlist and schedule auto-promote worker
        return ResponseEntity.accepted().build();
    }
}
