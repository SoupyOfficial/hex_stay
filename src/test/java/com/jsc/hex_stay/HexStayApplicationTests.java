package com.jsc.hex_stay;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
// Removed Testcontainers import to allow tests to run without Docker

@SpringBootTest(classes = HexStayApplication.class,
	properties = {
		"spring.autoconfigure.exclude="
		+ "org.springframework.boot.autoconfigure.jdbc.DataSourceAutoConfiguration,"
		+ "org.springframework.boot.autoconfigure.orm.jpa.HibernateJpaAutoConfiguration"
	})
class HexStayApplicationTests {

	@Test
	void contextLoads() {
	}

}
