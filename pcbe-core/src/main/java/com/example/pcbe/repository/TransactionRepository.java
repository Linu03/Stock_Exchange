package com.example.pcbe.repository;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import com.example.pcbe.entity.Transaction;

/**
 * Repository for Transaction entities.
 */
@Repository
public interface TransactionRepository extends JpaRepository<Transaction, Long> {

    /**
     * Find all transactions by ticker.
     */
    List<Transaction> findByTicker(String ticker);

    /**
     * Find all transactions by ticker, ordered by execution time descending.
     */
    List<Transaction> findByTickerOrderByExecutedAtDesc(String ticker);

    /**
     * Find all transactions involving a specific trader (as buyer or seller).
     */
    List<Transaction> findByBuyerNameOrSellerName(String buyerName, String sellerName);

    /**
     * Find all transactions ordered by execution time descending.
     */
    List<Transaction> findAllByOrderByExecutedAtDesc();
}
