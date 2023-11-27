class AddTargetPriceToProposalRequests < ActiveRecord::Migration
  def change
    add_column "requests", "target_price", :decimal, precision: 12, scale: 3, default: 0
  end
end
