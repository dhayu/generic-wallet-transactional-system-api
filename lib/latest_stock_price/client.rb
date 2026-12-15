require "json"
require "net/http"
require "openssl"
require "uri"

module LatestStockPrice
  class Client
    DEFAULT_HOST = "latest-stock-price.p.rapidapi.com"
    # /any is the only path with a third-party description. The history path is
    # an UNVERIFIED assumption; see README "Stock price API".
    DEFAULT_PATHS = { all: "/any", history: "/history" }.freeze

    # A transport takes (uri, headers) and returns [status, body].
    class NetHttpTransport
      def initialize(open_timeout:, read_timeout:)
        @open_timeout = open_timeout
        @read_timeout = read_timeout
      end

      def call(uri, headers)
        Net::HTTP.start(uri.host, uri.port, use_ssl: true,
          open_timeout: @open_timeout, read_timeout: @read_timeout) do |http|
          response = http.get(uri.request_uri, headers)
          [ response.code.to_i, response.body ]
        end
      end
    end

    attr_reader :source

    def initialize(api_key:, host: DEFAULT_HOST, paths: {}, transport: nil,
      open_timeout: 5, read_timeout: 10, source: "rapidapi")
      @api_key = api_key
      @host = host
      @paths = DEFAULT_PATHS.merge(paths.compact)
      @transport = transport || NetHttpTransport.new(open_timeout: open_timeout, read_timeout: read_timeout)
      @source = source
    end

    def price(symbol)
      wanted = require_value(symbol, "symbol")
      price_all.find { |row| row["symbol"].to_s.casecmp?(wanted) } or
        raise NotFoundError, "No price found for #{wanted}"
    end

    def prices(symbol, period)
      get(@paths[:history], symbol: require_value(symbol, "symbol"), period: require_value(period, "period"))
    end

    def price_all
      rows = get(@paths[:all])
      return rows if rows.is_a?(Array) && rows.all?(Hash)

      raise ParseError, "Unexpected response shape from the stock API"
    end

    private

    def require_value(value, name)
      text = value.to_s.strip
      raise ArgumentError, "#{name} is required" if text.empty?

      text
    end

    # Error messages never include headers, so the API key is not logged.
    def get(path, **query)
      raise ConfigurationError, "RAPIDAPI_KEY is not set" if @api_key.to_s.empty?

      uri = URI::HTTPS.build(host: @host, path: path, query: query.empty? ? nil : URI.encode_www_form(query))
      status, body = @transport.call(uri, { "X-RapidAPI-Key" => @api_key, "X-RapidAPI-Host" => @host })
      raise HTTPError, status unless (200..299).cover?(status)

      JSON.parse(body.to_s, decimal_class: BigDecimal)
    rescue JSON::ParserError
      raise ParseError, "Stock API returned invalid JSON"
    rescue Timeout::Error
      raise TimeoutError, "Stock API request timed out"
    rescue SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError => error
      raise NetworkError, "Could not reach the stock API (#{error.class})"
    end
  end
end
