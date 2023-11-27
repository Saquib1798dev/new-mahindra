class AddResponseUomToProposalRequests < ActiveRecord::Migration
  def change
    add_column :requests, :response_uom, :string
  end
end
