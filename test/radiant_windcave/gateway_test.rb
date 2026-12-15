require "test_helper"
require "json"
require "open3"
require "rbconfig"

class GatewayTest < Minitest::Test
  G = RadiantWindcave::Gateway
  OLD = File.expand_path("../legacy/nzffa", __dir__)

  # Stands in for Windcave: records each request and answers from a list.
  class FakeWindcave
    attr_reader :requests
    def initialize(*answers) = (@answers = answers; @requests = [])
    def request(request, uri) = (@requests << [request, uri]; @answers.shift)
  end

  SESSION = { "id" => "00001200030240010c9e7ceadd26a6d8", "state" => "init",
              "links" => [{ "href" => "https://sec.windcave.com/api/v1/sessions/00001200030240010c9e7ceadd26a6d8", "rel" => "self", "method" => "GET" },
                          { "href" => "https://sec.windcave.com/pxmi3/EF4054F622D6C4C1B", "rel" => "hpp", "method" => "REDIRECT" }] }.freeze

  def done(state: "complete", authorised: true, amount: "45.50", text: "APPROVED")
    { "id" => SESSION["id"], "state" => state, "amount" => amount, "currency" => "NZD", "merchantReference" => "Order:7",
      "transactions" => state == "complete" ? [{ "authorised" => authorised, "responseText" => text, "amount" => amount }] : [] }
  end

  def gateway(*answers, **options) = G.new(username: "NZFFA_Rest", api_key: "secret", transport: FakeWindcave.new(*answers), **options)

  def test_starting_a_payment
    gw = gateway([202, JSON.generate(SESSION)])
    start = gw.start(amount: BigDecimal("45.5"), reference: "Order:7", return_url: "https://site/orders/payment_finished")
    assert_equal ["https://sec.windcave.com/pxmi3/EF4054F622D6C4C1B", SESSION["id"]], [start.url, start.id]
    request, uri = gw.instance_variable_get(:@transport).requests.first
    assert_equal ["POST", "https://sec.windcave.com/api/v1/sessions"], [request.method, uri.to_s]
    assert_equal "Basic #{['NZFFA_Rest:secret'].pack('m0')}", request["Authorization"]
    assert_equal "application/json", request["Content-Type"]
    back = "https://site/orders/payment_finished"
    assert_equal({ "type" => "purchase", "amount" => "45.50", "currency" => "NZD", "merchantReference" => "Order:7",
                   "callbackUrls" => { "approved" => back, "declined" => back, "cancelled" => back } }, JSON.parse(request.body))
  end

  def test_notifications_and_test_host
    gw = gateway([202, JSON.generate(SESSION)], host: "uat.windcave.com", currency: "AUD")
    gw.start(amount: 10, reference: "Order:7", return_url: "https://site/back", notification_url: "https://site/notify")
    request, uri = gw.instance_variable_get(:@transport).requests.first
    assert_equal "uat.windcave.com", uri.host
    assert_equal ["AUD", "https://site/notify"], JSON.parse(request.body).values_at("currency", "notificationUrl")
  end

  def test_windcave_errors
    assert_raises(RadiantWindcave::Error) { gateway([401, "{}"]).start(amount: 10, reference: "Order:7", return_url: "x") }
    no_page = SESSION.merge("links" => SESSION["links"].first(1))
    assert_raises(RadiantWindcave::Error) { gateway([202, JSON.generate(no_page)]).start(amount: 10, reference: "Order:7", return_url: "x") }
    assert_raises(ArgumentError) { G.amount(0) }
    assert_raises(RadiantWindcave::Error) { gateway([500, JSON.generate(done)]).result("sessionId" => SESSION["id"]) }
  end

  def test_results
    gw = gateway([200, JSON.generate(done)])
    result = gw.result("sessionId" => SESSION["id"])
    assert_equal ["Order:7", true, BigDecimal("45.5"), "APPROVED"], result.to_h.values
    request, uri = gw.instance_variable_get(:@transport).requests.first
    assert_equal ["GET", "https://sec.windcave.com/api/v1/sessions/#{SESSION['id']}", nil], [request.method, uri.to_s, request.body]

    declined = gateway([200, JSON.generate(done(authorised: false, text: "DECLINED"))]).result(sessionId: SESSION["id"])
    assert_equal [false, "DECLINED"], [declined.paid, declined.message]
    waiting = gateway([200, JSON.generate(done(state: "init"))]).result("sessionId" => SESSION["id"])
    assert_equal [false, "init"], [waiting.paid, waiting.message]
    unfinished = done.merge("state" => "pending")
    refute gateway([200, JSON.generate(unfinished)]).result("sessionId" => SESSION["id"]).paid, "only a complete session"
  end

  def test_only_session_ids_are_looked_up
    ["", nil, "../transactions", "abc?x=1", "a" * 65].each do |id|
      assert_raises(RadiantWindcave::Error, id.inspect) { gateway.result("sessionId" => id) }
    end
  end

  # The old PxPay code's amount format (a copy in test/legacy/nzffa), run
  # in a separate Ruby: the same for every amount from a dollar up.
  def test_amounts_match_the_old_code
    amounts = %w[1 1.5 9.99 10 45.5 100.005 1234.56 20000]
    script = <<~'RUBY'
      require "bigdecimal"
      module HTTParty; def self.included(*) = nil; end
      $LOADED_FEATURES << "httparty.rb"
      load ARGV[0]
      puts ARGV[1..].map { |a| PxPayParty.format_amount(BigDecimal(a)) }
    RUBY
    out, err, status = Open3.capture3(RbConfig.ruby, "-e", script, File.join(OLD, "px_pay_party.rb"), *amounts)
    assert status.success?, err
    assert_equal out.lines.map(&:chomp), amounts.map { G.amount(_1) }
    assert_equal "0.50", G.amount("0.5"), "the old code sent .50"
  end

  def test_the_old_code_used_pxpay_1
    old = File.read(File.join(OLD, "px_pay_party.rb"))
    assert_includes old, "API_URL = 'https://sec.paymentexpress.com/pxpay/pxaccess.aspx'"
    assert_includes old, "'UrlFail' => params[:return_url],"
    assert_includes old, "'UrlSuccess' => params[:return_url] }."
  end
end
