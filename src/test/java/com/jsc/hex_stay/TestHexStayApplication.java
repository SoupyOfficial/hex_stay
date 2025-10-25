package com.jsc.hex_stay;

import org.springframework.boot.SpringApplication;

public class TestHexStayApplication {

	public static void main(String[] args) {
		SpringApplication.from(HexStayApplication::main).with(TestcontainersConfiguration.class).run(args);
	}

}
