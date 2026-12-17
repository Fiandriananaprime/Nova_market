-- Runs once when the local PostgreSQL volume is first initialized.
-- PostgreSQL creates POSTGRES_DB (nova_auth_service) automatically; create the rest.
CREATE DATABASE nova_user_service;
CREATE DATABASE nova_product_service;
CREATE DATABASE nova_store_service;
CREATE DATABASE nova_order_service;
CREATE DATABASE nova_payment_service;
CREATE DATABASE nova_delivery_service;
CREATE DATABASE nova_admin_service;
CREATE DATABASE nova_notification_service;
CREATE DATABASE novamarket_exports;
CREATE DATABASE mock_mobile_provider;
