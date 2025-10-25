package com.jsc.hex_stay.web;

import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping(path = "/webhooks")
public class WebhooksController {

    @PostMapping(path = "/stripe")
    public ResponseEntity<Void> stripe(@RequestBody(required = false) Map<String, Object> payload) {
        // TODO: Verify webhook signature and handle events
        return ResponseEntity.ok().build();
    }
}
