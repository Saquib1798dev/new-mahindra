require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
Rails.env ||= ActiveSupport::StringInquirer.new('development')


star_direct_id = 2
attero_id      = 974
def print_breakup(grouped, company_name)
  puts ""
  puts ""
  puts "**************************"
  puts company_name
  puts "**************************"
  total = 0
  grouped.map do |k, v|
    puts "#{v}	#{Company.find(k).try(:name)}"
    total = total + v
  end
  puts "------------------"
  puts "#{total}	TOTAL"
  puts "------------------"
end

if ARGV.size == 2
  start_date = ARGV.shift.to_date
  end_date_plus_one   = (ARGV.shift.to_date + 1).to_date
else
  today             = Date.current
  start_date        = today.prev_month.beginning_of_month
  end_date_plus_one = today.beginning_of_month
end

# star direct
grouped = Lr.where(:state =>  Lr::DELIVERED, :service_provider_id => star_direct_id).
             where("exists (select '1' from events where event_type = ? 
                   AND eventable_type = ? AND eventable_id = transport_orders.id 
                   AND created_at BETWEEN ? AND ?)",
                   Event::DELIVERED, TransportOrder.to_s, start_date, end_date_plus_one).
             group('consignor_company_id').
             count
print_breakup(grouped, "Star Direct")

# Attero

grouped = Lr.where(:state =>  Lr::DELIVERED, :shipper_id => attero_id).
             where("exists (select '1' from events where event_type = ? 
                   AND eventable_type = ? AND eventable_id = transport_orders.id 
                   AND created_at BETWEEN ? AND ?)",
                   Event::DELIVERED, TransportOrder.to_s, start_date, end_date_plus_one).
             group('consignor_company_id').
             count
print_breakup(grouped, "Attero")

Quote.where(:requester_id => attero_id).where("created_at BETWEEN ? AND ?", start_date, end_date_plus_one).group(:status).count
Quote.where(:requester_id => attero_id, :status => 'PROCESSED').where("created_at BETWEEN ? AND ?", start_date, end_date_plus_one).group(:is_booked).count
#=> #<OrderedHash {"CLOSED"=>4, "CONSIGNMENTS_CREATED"=>118, "CANCELED"=>7, "PROCESSED"=>60}>
#=> #<OrderedHash {false=>1, true=>59}>

