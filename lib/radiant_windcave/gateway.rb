require "bigdecimal"
require "json"
require "net/http"
require "uri"

module RadiantWindcave
  class Error < StandardError; end

  # Takes payments through Windcave's hosted payment page, with its REST
  # API: create a session, send the member to its "hpp" link, and when
  # they come back (or Windcave notifies the site) look the session up.
  #
  # It answers the two calls the membership manager's OnlinePayments asks of a
  # payment provider, start and result, so a site installs it with
  #
  #   RadiantMembershipManager::OnlinePayments.gateway =
  #     RadiantWindcave::Gateway.new(**Rails.application.credentials.windcave)
  #
  # where the credentials hold username, api_key and, for testing, host.
  #
  # The old code (NZFFA's lib/px_pay_party.rb, bf0b6f3) used PxPay 1.0,
  # which Windcave now lists as legacy.
  class Gateway
    LIVE_HOST = "sec.windcave.com"

    # What start and result return. The same fields as the membership
    # manager's OnlinePayments::Start and OnlinePayments::Result, which this gem
    # doesn't depend on.
    Start = Data.define(:url, :id)
    Result = Data.define(:reference, :paid, :amount, :message)

    attr_reader :host, :currency

    # transport: something that answers request(Net::HTTPRequest, uri) with
    # [status, body], for the tests; Net::HTTP by default.
    def initialize(username:, api_key:, host: LIVE_HOST, currency: "NZD", transport: nil)
      @authorization = "Basic #{["#{username}:#{api_key}"].pack("m0")}"
      @host = host
      @currency = currency
      @transport = transport || NetHttp.new
    end

    def available? = true

    # Creates a session for amount, and returns its payment page. The
    # member comes back to return_url whether the payment was approved,
    # declined or cancelled, as with the old code's one return address;
    # Windcave adds ?sessionId=... to it.
    def start(amount:, reference:, return_url:, notification_url: nil)
      body = { type: "purchase", amount: self.class.amount(amount), currency:, merchantReference: reference,
               callbackUrls: { approved: return_url, declined: return_url, cancelled: return_url } }
      body[:notificationUrl] = notification_url if notification_url
      session = call(Net::HTTP::Post, "/api/v1/sessions", body)
      hpp = Array(session["links"]).find { |link| link["rel"] == "hpp" }
      raise Error, "Windcave gave no payment page" unless hpp

      Start.new(url: hpp["href"], id: session["id"])
    end

    # Looks up the session Windcave sent the member back with (or notified
    # the site about), from params["sessionId"]. A payment went through
    # only if the session is complete and its first transaction was
    # authorised, as Windcave's guide says.
    def result(params)
      id = params["sessionId"] || params[:sessionId]
      raise Error, "Not a Windcave session id" unless id.to_s.match?(/\A[0-9a-zA-Z]{1,64}\z/)

      session = call(Net::HTTP::Get, "/api/v1/sessions/#{id}")
      transaction = Array(session["transactions"]).first || {}
      complete = session["state"] == "complete"
      Result.new(reference: session["merchantReference"], paid: complete && transaction["authorised"] == true,
                 amount: BigDecimal((transaction["amount"] || session["amount"] || 0).to_s),
                 message: complete ? transaction["responseText"].to_s : session["state"].to_s)
    end

    # Windcave's amount: a string with two decimals, "45.50".
    def self.amount(value)
      cents = (BigDecimal(value.to_s) * 100).round.to_i
      raise ArgumentError, "Amount must be more than zero" unless cents.positive?

      format("%d.%02d", cents / 100, cents % 100)
    end

    private

    def call(method, path, body = nil)
      uri = URI::HTTPS.build(host:, path:)
      request = method.new(uri)
      request["Authorization"] = @authorization
      request["Content-Type"] = "application/json"
      request["Accept"] = "application/json"
      request.body = JSON.generate(body) if body
      status, text = @transport.request(request, uri)
      raise Error, "Windcave answered #{status}" unless (200..299).cover?(status.to_i)

      JSON.parse(text)
    end

    class NetHttp
      def request(request, uri)
        response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 30) do |http|
          http.request(request)
        end
        [response.code.to_i, response.body]
      end
    end
  end
end
