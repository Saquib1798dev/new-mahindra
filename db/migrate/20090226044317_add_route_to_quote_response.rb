class AddRouteToQuoteResponse < ActiveRecord::Migration
  def self.up
    add_column :quote_tenders_responses, :route_description, :text
  end

  def self.down
    remove_column :quote_tenders_responses, :route_description
  end
end
