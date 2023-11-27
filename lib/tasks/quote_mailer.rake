namespace :quote_mailer do
  desc "Mail quotes responses to shipper"
  task :mail => :environment do
    puts "[#{Rails.env}] running mailer script at #{Time.current}"
    SCRIPT = Rails.root.to_s + '/lib/quote_response_mailer.rb'
    system "ruby #{SCRIPT}"
  end
end

