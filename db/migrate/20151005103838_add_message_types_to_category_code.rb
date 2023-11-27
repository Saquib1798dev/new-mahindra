class AddMessageTypesToCategoryCode < ActiveRecord::Migration
  def up
    ['GENERAL', 'DOCUMENT_PREPARATION', 'PACKING', 'OPERATION_EXCEPTIONS', 'FREIGHT_RATING_EXCEPTIONS', 'IMPORT_EXCEPTIONS'].each do |msg_type|
      CategoryCode.create!(name: msg_type, category: SHIPX_MESSAGE_TYPE_LIST)
    end

    ['GENERAL', 'DOCUMENT_PREPARATION', 'PACKING'].each do |msg_type|
      CategoryCode.create!(name: msg_type, category: USER_ALLOWED_SHIPX_MESSAGE_TYPE_LIST)
    end
  end

  def down
    # CategoryCode.where(category: SHIPX_MESSAGE_TYPE_LIST).delete_all
    # CategoryCode.where(category: USER_ALLOWED_SHIPX_MESSAGE_TYPE_LIST).delete_all
  end
end
