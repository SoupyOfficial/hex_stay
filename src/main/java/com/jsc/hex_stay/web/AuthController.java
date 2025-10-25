package com.jsc.hex_stay.web;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.jsc.hex_stay.web.dto.AuthTokens;
import com.jsc.hex_stay.web.dto.LoginRequest;

import jakarta.validation.Valid;

@RestController
@RequestMapping(path = "/auth")
public class AuthController {

    @PostMapping(path = "/login")
    public ResponseEntity<AuthTokens> login(@Valid @RequestBody LoginRequest request) {
        // TODO: Implement real authentication and JWT issuance
        AuthTokens tokens = new AuthTokens("dev-access-token", "dev-refresh-token", 3600);
        return ResponseEntity.ok(tokens);
    }
}
