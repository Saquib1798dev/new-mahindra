class ChangeDefaultOfAutogenerateTransportersToTrue < ActiveRecord::Migration
  def up
    change_column_default "proposal_request_headers", "autogenerate_transporters", true
  end

  def down
    change_column_default "proposal_request_headers", "autogenerate_transporters", false
  end
end
