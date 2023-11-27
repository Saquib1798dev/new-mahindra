class CreateQuoteTtResponses < ActiveRecord::Migration
  def self.up
    create_table :quote_tt_responses do |t|
      t.integer  "quote_tenders_response_id"
      t.float    "total"
      t.string   "status"
      t.text     "terms_and_conditions"

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :quote_tt_responses
  end
end
