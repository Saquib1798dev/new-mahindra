class AddIsRoundtripToProposalRequests < ActiveRecord::Migration
  def change
    add_column :requests, :is_roundtrip, :boolean, default: false
  end
end
