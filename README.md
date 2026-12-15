# radiant_windcave

Online payments through Windcave's hosted payment page, for the Radiant
membership manager and the conference gem. It uses Windcave's REST API,
which Windcave recommends for new integrations. NZFFA's old code used
PxPay 1.0, which Windcave now lists as legacy.

The membership manager takes online payments through whichever payment
provider gem a site installs. With none, the site takes no online
payments. This gem is the provider NZFFA and Specialty Timbers use;
another organisation can install a different one.

## Setting it up

Windcave issues a REST API username and API key. Keep them in the site's
encrypted credentials (`bin/rails credentials:edit`):

```yaml
windcave:
  username: YourRestUsername
  api_key: your-api-key
  # host: uat.windcave.com   # Windcave's test host, while testing
  # currency: NZD
```

Then, in an initializer:

```ruby
RadiantMembershipManager::OnlinePayments.gateway =
  RadiantWindcave::Gateway.new(**Rails.application.credentials.windcave)
```

## How a payment goes

1. `start` creates a session for the amount, with a reference such as
   `Order:7`, and returns Windcave's payment page for the member.
2. Windcave sends the member back to the site's return address, adding
   `?sessionId=...`. It does the same whether the payment was approved,
   declined or cancelled, as the old code's one return address did.
3. `result` looks the session up. A payment went through only if the
   session is complete and its first transaction was authorised.

Windcave can also notify the site in the background (`notification_url`)
in case the member never comes back. The two can arrive in either order,
so the membership manager pays an order only once, and only if the
amount paid matches the order.

## To confirm with Windcave before going live

- The test host. This gem assumes `uat.windcave.com`; Windcave's guide
  doesn't name it.
- That the Basic authorization is the REST username and API key, as
  usual for HTTP Basic; the guide shows only a placeholder.
- Which session states can come back besides `init` and `complete`.

## Tests

```bash
bundle exec rake test
```

The tests stand in for Windcave, and check the amount format against a
copy of the old PxPay code in `test/legacy/nzffa`.
