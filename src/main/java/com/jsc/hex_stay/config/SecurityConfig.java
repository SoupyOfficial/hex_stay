package com.jsc.hex_stay.config;

import java.security.KeyFactory;
import java.security.interfaces.RSAPublicKey;
import java.security.spec.X509EncodedKeySpec;
import java.util.Base64;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    private static final Logger log = LoggerFactory.getLogger(SecurityConfig.class);

    @Value("${JWT_PUBLIC_KEY:}")
    private String jwtPublicKeyPem;

    @Bean
    SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        boolean jwtEnabled = parsePublicKey(jwtPublicKeyPem) != null;

        http
            .csrf(csrf -> csrf.disable())
            .cors(Customizer.withDefaults())
            .sessionManagement(sm -> sm.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                // Allow unauthenticated endpoints
                .requestMatchers("/actuator/health", "/actuator/info").permitAll()
                .requestMatchers("/auth/login").permitAll()
                .requestMatchers("/webhooks/stripe").permitAll()
                .requestMatchers("/ical/**").permitAll()
                // All others require authentication if JWT is enabled
                .anyRequest().access((authentication, context) -> {
                    if (jwtEnabled) {
                        return org.springframework.security.authorization.AuthenticatedAuthorizationManager.authenticated().check(authentication, context);
                    }
                    return new org.springframework.security.authorization.AuthorizationDecision(true);
                })
            );

        if (jwtEnabled) {
            RSAPublicKey publicKey = parsePublicKey(jwtPublicKeyPem);
            log.info("JWT resource server enabled (public key provided)");
            http.oauth2ResourceServer(oauth2 -> oauth2.jwt(jwt -> jwt.decoder(NimbusJwtDecoder.withPublicKey(publicKey).build())));
        } else {
            log.warn("JWT_PUBLIC_KEY not provided. All endpoints are open except those explicitly restricted.");
        }

        return http.build();
    }

    private static RSAPublicKey parsePublicKey(String pem) {
        try {
            if (pem == null || pem.isBlank()) return null;
            String normalized = pem.replace("-----BEGIN PUBLIC KEY-----", "")
                                   .replace("-----END PUBLIC KEY-----", "")
                                   .replaceAll("\\s", "");
            byte[] decoded = Base64.getDecoder().decode(normalized);
            X509EncodedKeySpec spec = new X509EncodedKeySpec(decoded);
            return (RSAPublicKey) KeyFactory.getInstance("RSA").generatePublic(spec);
        } catch (Exception e) {
            log.error("Failed to parse JWT public key: {}", e.getMessage());
            return null;
        }
    }
}
