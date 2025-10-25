package com.jsc.hex_stay.web.dto;

public record AuthTokens(
        String accessToken,
        String refreshToken,
        Integer expiresIn
) {}
