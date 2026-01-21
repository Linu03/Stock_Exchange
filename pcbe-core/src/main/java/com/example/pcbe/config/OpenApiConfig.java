package com.example.pcbe.config;

import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Contact;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.servers.Server;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.util.List;

/**
 * OpenAPI/Swagger configuration for API documentation.
 */
@Configuration
public class OpenApiConfig {

    /**
     * Configure OpenAPI documentation with custom metadata.
     *
     * @return OpenAPI configuration
     */
    @Bean
    public OpenAPI customOpenApi() {
        return new OpenAPI()
                .info(new Info()
                        .title("PCBE Stock Exchange API")
                        .version("1.0.0")
                        .description("Order Matching Engine API for stock trading operations")
                        .contact(new Contact()
                                .name("PCBE Team")
                                .email("contact@pcbe.example.com")))
                .servers(List.of(
                        new Server().url("http://localhost:8080").description("Local Development")));
    }
}