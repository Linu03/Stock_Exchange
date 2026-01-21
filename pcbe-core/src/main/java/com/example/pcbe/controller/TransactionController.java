package com.example.pcbe.controller;

import java.util.List;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.example.pcbe.dto.TransactionResponse;
import com.example.pcbe.service.TransactionService;

import lombok.RequiredArgsConstructor;

/**
 * REST controller for transaction history.
 */
@RestController
@RequestMapping("/api/transactions")
@RequiredArgsConstructor
public class TransactionController {

    private final TransactionService transactionService;

    /**
     * Get all transactions.
     */
    @GetMapping
    public ResponseEntity<List<TransactionResponse>> getAllTransactions() {
        List<TransactionResponse> transactions = transactionService.getAllTransactions();
        return ResponseEntity.ok(transactions);
    }

    /**
     * Get transactions by ticker.
     */
    @GetMapping("/ticker/{ticker}")
    public ResponseEntity<List<TransactionResponse>> getTransactionsByTicker(
            @PathVariable String ticker) {
        List<TransactionResponse> transactions = transactionService.getTransactionsByTicker(ticker);
        return ResponseEntity.ok(transactions);
    }

    /**
     * Get transactions by trader name.
     */
    @GetMapping("/trader/{traderName}")
    public ResponseEntity<List<TransactionResponse>> getTransactionsByTrader(
            @PathVariable String traderName) {
        List<TransactionResponse> transactions = transactionService.getTransactionsByTrader(traderName);
        return ResponseEntity.ok(transactions);
    }
}
