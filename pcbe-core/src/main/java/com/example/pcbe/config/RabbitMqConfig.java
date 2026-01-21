package com.example.pcbe.config;

import org.springframework.amqp.core.Binding;
import org.springframework.amqp.core.BindingBuilder;
import org.springframework.amqp.core.DirectExchange;
import org.springframework.amqp.core.Queue;
import org.springframework.amqp.rabbit.connection.ConnectionFactory;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.amqp.support.converter.Jackson2JsonMessageConverter;
import org.springframework.amqp.support.converter.MessageConverter;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;

/**
 * RabbitMQ configuration for the stock exchange event system.
 */
@Configuration
public class RabbitMqConfig {

    // Exchange
    public static final String EXCHANGE_NAME = "stock.exchange";

    // Queues
    public static final String ORDER_PLACED_QUEUE = "order.placed";
    public static final String ORDER_MATCHED_QUEUE = "order.matched";

    // Routing Keys
    public static final String ORDER_PLACED_ROUTING_KEY = "order.placed";
    public static final String ORDER_MATCHED_ROUTING_KEY = "order.matched";

    @Bean
    public DirectExchange stockExchange() {
        return new DirectExchange(EXCHANGE_NAME);
    }

    @Bean
    public Queue orderPlacedQueue() {
        return new Queue(ORDER_PLACED_QUEUE, true);
    }

    @Bean
    public Queue orderMatchedQueue() {
        return new Queue(ORDER_MATCHED_QUEUE, true);
    }

    @Bean
    public Binding orderPlacedBinding(Queue orderPlacedQueue, DirectExchange stockExchange) {
        return BindingBuilder.bind(orderPlacedQueue)
                .to(stockExchange)
                .with(ORDER_PLACED_ROUTING_KEY);
    }

    @Bean
    public Binding orderMatchedBinding(Queue orderMatchedQueue, DirectExchange stockExchange) {
        return BindingBuilder.bind(orderMatchedQueue)
                .to(stockExchange)
                .with(ORDER_MATCHED_ROUTING_KEY);
    }

    @Bean
    public MessageConverter jsonMessageConverter() {
        ObjectMapper objectMapper = new ObjectMapper();
        objectMapper.registerModule(new JavaTimeModule());
        objectMapper.disable(SerializationFeature.WRITE_DATES_AS_TIMESTAMPS);
        return new Jackson2JsonMessageConverter(objectMapper);
    }

    @Bean
    public RabbitTemplate rabbitTemplate(ConnectionFactory connectionFactory) {
        RabbitTemplate rabbitTemplate = new RabbitTemplate(connectionFactory);
        rabbitTemplate.setMessageConverter(jsonMessageConverter());
        return rabbitTemplate;
    }
}
