class AddNewMessageTypes < ActiveRecord::Migration
  def up
    CategoryCode.create!(name: 'INVOICE_ACTION_REQUIRED', category: SHIPX_MESSAGE_TYPE_LIST)
    CategoryCode.create!(name: 'INVOICE_ACTION_REQUIRED', category: USER_ALLOWED_SHIPX_MESSAGE_TYPE_LIST)
  end
end
