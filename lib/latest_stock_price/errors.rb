module LatestStockPrice
  class Error < StandardError; end
  class ConfigurationError < Error; end
  class NetworkError < Error; end
  class TimeoutError < NetworkError; end
  class ParseError < Error; end
  class NotFoundError < Error; end

  class HTTPError < Error
    attr_reader :status

    def initialize(status)
      @status = status
      super("Stock API responded with HTTP #{status}")
    end
  end
end
