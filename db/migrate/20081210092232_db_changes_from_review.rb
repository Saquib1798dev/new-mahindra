class DbChangesFromReview < ActiveRecord::Migration
  def self.up
    # consignments and related tables
    add_column :consignments, :customer_invoice_value, :string
    rename_column :consignments, :invoice_number, :customer_invoice_number
    rename_column :consignments, :number, :consignment_number
    add_column :consignment_contents, :consignment_id, :integer
    add_column :consignments, :pickup_expected_at, :datetime
    add_column :consignments, :delivery_expected_at, :datetime
    add_column :receiving_notes, :picked_up_at, :datetime
    rename_column :receiving_notes, :arrival_at, :delivered_at
    add_column :consignment_items, :consignment_id, :datetime

    # facilities table
    remove_column :facilities, :address
    add_column :facilities, :address_line1, :string, :limit => 60
    add_column :facilities, :address_line2, :string, :limit => 60
    add_column :facilities, :address_line3, :string, :limit => 60
    add_column :facilities, :city, :string, :limit => 20
    add_column :facilities, :state, :string, :limit => 20
    add_column :facilities, :pin, :string, :limit => 8

    # LR
    add_column :lrs, :transporter_company_id, :integer
    add_column :lrs, :trip_id, :integer
    add_column :lrs, :transporter_pickup_contact_id, :integer
    add_column :lrs, :transporter_delivery_contact_id, :integer

    # Vehicle
    add_column :vehicles, :chasis_number, :string
    add_column :vehicles, :vehicle_type, :string

    # receiving_notes
    add_column :receiving_notes, :notes, :text

    # Analogous to consignment_contents
    create_table "received_consignment_contents", :force => true do |t|
      t.column :description, :string
      t.column :units_recieved, :integer
      t.column :unit_type, :string
      t.column :weight, :string
      t.column :units_damaged, :integer
      t.column :units_short, :integer

      t.timestamps
    end

    # users
    add_column :users, :phone_number, :string, :limit => 20
    add_column :users, :fax_number, :string, :limit => 20

    # events
    add_column :events, :notes, :text
    add_column :events, :distance_from_location, :string

  end

  def self.down
    remove_column :consignments, :customer_invoice_value
    rename_column :consignments, :customer_invoice_number, :invoice_number
    rename_column :consignments, :consignment_number, :number
    
    remove_column :consignment_contents, :consignment_id
    remove_column :consignments, :pickup_expected_at
    remove_column :consignments, :delivery_expected_at
    remove_column :receiving_notes, :picked_up_at
    rename_column :receiving_notes, :delivered_at, :arrival_at
    remove_column :consignment_items, :consignment_id

    # facilities table
    add_column :facilities, :address, :string
    remove_column :facilities, :address_line1
    remove_column :facilities, :address_line2
    remove_column :facilities, :address_line3
    remove_column :facilities, :city, :string
    remove_column :facilities, :state, :string
    remove_column :facilities, :pin, :string

    # LR
    remove_column :lrs, :transporter_company_id
    remove_column :lrs, :trip_id
    remove_column :lrs, :transporter_pickup_contact_id
    remove_column :lrs, :transporter_delivery_contact_id

    # Vehicle
    remove_column :vehicles, :chasis_number
    remove_column :vehicles, :vehicle_type

    # receiving_notes
    remove_column :receiving_notes, :notes

    drop_table "received_consignment_contents"

    # users
    remove_column :users, :phone_number
    remove_column :users, :fax_number

    # events
    remove_column :events, :notes
    remove_column :events, :distance_from_location
  end
end
