#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "closing old transport orders..."
transport_orders_to_be_closed = []
TransportOrder.all.each do |transport_order| 
  requestable = transport_order.requestable
  if requestable.present? 
    if requestable.is_a?(Manifest) && requestable.closed?
      transport_orders_to_be_closed.push(transport_order.id)
    elsif requestable.is_a?(Lr) && requestable.delivered?
      transport_orders_to_be_closed.push(transport_order.id)
    end
  end
end

delivered_at = Time.current
out = TransportOrder.where(:id => transport_orders_to_be_closed).update_all(:state => Lr::DELIVERED, :delivered_at => delivered_at)
puts "**************************"
puts "Total records: #{out}"
puts "Records modified: [#{transport_orders_to_be_closed.join(', ')}]"
puts "**************************"
