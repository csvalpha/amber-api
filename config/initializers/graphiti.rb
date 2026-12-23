# Graphiti serves the v2 API (app/resources/v2)
Rails.application.config.after_initialize do
  # Sideloads run one after another: concurrent sideloads would each take an extra database
  # connection per request, which the connection pool is not sized for
  Graphiti.config.concurrency = false
end
