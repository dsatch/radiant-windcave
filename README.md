# radiant_windcave

Online payments through Windcave's hosted payment page, for the Radiant
membership manager and the conference gem. It uses Windcave's REST API,
which Windcave recommends for new integrations. NZFFA's old code used
PxPay 1.0, which Windcave now lists as legacy.

It's a Radiant extension. Installing it offers Windcave to the membership
manager as a payment provider, and the membership manager's
`membership.payment_provider` setting chooses it (or another installed
provider, or none, for no online payments). This gem is the provider
NZFFA and Specialty Timbers use; another organisation can install a
different one. The gateway also works on its own, outside Radiant.

## Setting it up

1. Add it to the site's Gemfile:

   ```ruby
   gem "radiant_windcave", github: "dsatch/radiant-windcave", branch: "rails8"
   ```

   and run the migrations, which store its setting's default.

2. Windcave issues a REST API username and API key. They're secrets, so
   keep them in the site's encrypted credentials
   (`bin/rails credentials:edit`):

   ```yaml
   windcave:
     username: YourRestUsername
     api_key: your-api-key
   ```

3. On the Settings screen, set `membership.payment_provider` to Windcave.
   `windcave.test_mode?` takes payments on Windcave's test host, where no
   card is charged; leave it off for real payments. Payments are in the
   membership manager's `membership.currency`.

Settings changes count from the next payment. If Windcave is chosen but
the credentials are missing, members aren't offered online payment and
the log says why.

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
bundle exec rake
```

The gateway's tests stand in for Windcave, and check the amount format
against a copy of the old PxPay code in `test/legacy/nzffa`. Then
`rake test:rails` boots Radiant with the membership manager and checks
that Windcave is offered, chosen and made from the credentials and
settings.

## Acknowledgements

Written by Dean Satchell.

## Licence

MIT. See [LICENSE](LICENSE).
