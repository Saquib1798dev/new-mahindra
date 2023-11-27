class AddShowLowestQuoteIndicatorToRfp < ActiveRecord::Migration
  def change
    add_column :proposal_request_headers, :show_lowest_quote, :boolean, default: false
  end
end
