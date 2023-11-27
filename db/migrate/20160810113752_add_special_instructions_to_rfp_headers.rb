class AddSpecialInstructionsToRfpHeaders < ActiveRecord::Migration
  def change
    add_column :proposal_request_headers, :special_instructions, :text
  end
end
