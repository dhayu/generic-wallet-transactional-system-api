# Demo data for local use. Safe to run more than once.
abort "Demo seeds are not meant for production" if Rails.env.production?

password = ENV.fetch("SEED_PASSWORD", "password123")

alice, bob = [ [ "Alice", "alice@example.com" ], [ "Bob", "bob@example.com" ] ].map do |name, email|
  User.find_by(email: email) || User.create!(name: name, email: email, password: password)
end
team = Team.find_or_create_by!(name: "Platform Team")
[ [ "RELIANCE", "Reliance Industries" ], [ "TCS", "Tata Consultancy Services" ], [ "INFY", "Infosys" ] ].each do |symbol, name|
  Stock.find_or_create_by!(symbol: symbol) { |stock| stock.name = name }
end

WalletServices::Deposit.new(wallet: alice.wallet, amount: "1000", reference: "seed", description: "Opening balance").call

puts "Users: alice@example.com, bob@example.com (password: #{password})"
puts "Wallet ids: Alice=#{alice.wallet.id} Bob=#{bob.wallet.id} Team=#{team.wallet.id}"
