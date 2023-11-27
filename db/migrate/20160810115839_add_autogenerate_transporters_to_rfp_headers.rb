class AddAutogenerateTransportersToRfpHeaders < ActiveRecord::Migration
  def change
    add_column :proposal_request_headers, :autogenerate_transporters, :boolean, default: false
  end
end
