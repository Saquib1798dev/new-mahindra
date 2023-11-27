# Be sure to restart your server when you modify this file.
if Rails.application.config.shipx_server_side_session && Rails.application.config.trusted_cache_stores.include?(Rails.cache.class.class_name)
  Migration::Application.config.session_store ActionDispatch::Session::CacheStore, :key => '_migration_31_session' , expire_after: Rails.application.config.shipx_session_timeout
else
  Rails.logger.warn("Server Side Session configured but Cachestore is not trusted. Switching to Default") if Rails.application.config.shipx_server_side_session
  Migration::Application.config.session_store :cookie_store, :key => '_migration_31_session' , expire_after: Rails.application.config.shipx_session_timeout
end

# Use the database for sessions instead of the cookie-based default,
# which shouldn't be used to store highly confidential information
# (create the session table with "rails generate session_migration")
# Migration::Application.config.session_store :active_record_store
