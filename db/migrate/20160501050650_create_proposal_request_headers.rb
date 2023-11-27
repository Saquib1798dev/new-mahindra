class CreateProposalRequestHeaders < ActiveRecord::Migration
  def change
    create_table :proposal_request_headers do |t|
      t.integer :requester_id
      t.datetime :starts_at
      t.datetime :ends_at
      t.datetime :due_at
      t.string :reference
      t.text :notes
      t.boolean :review_before_sending, default: false
      t.boolean :closed, default: false
      t.integer :service_option_id
      t.string :direction, default: "outbound", limit: 10
      t.string :additional_contact_name
      t.string :additional_email
      t.string :additional_mobile, limit: 20

      t.timestamps
    end
  end
end
