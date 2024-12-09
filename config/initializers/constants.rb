IMPORT_LOG = Rails.root.to_s + '/log/import.log'
MAILER_LOG = Rails.root.to_s + '/log/mailer.log'
CRON_LOG   = Rails.root.to_s + '/log/cron_log.log'
INR = "INR"

# shipX admin email IDs for notification on new quote receipt
NEW_QUOTE_NOTIFICATION_EMAIL_LIST = "akalale@shipx.in, abhinav@shipx.in, 9880058473@airtelkk.com"

INDIAN_STATES = ["Andaman and Nicobar Islands", "Andhra Pradesh",
                 "Arunachal Pradesh", "Assam", "Bihar",
                 "Chandigarh", "Chattisgarh", "Dadar and Nagar Haveli",
                 "Daman and Diu", "Delhi", "Goa", "Gujarat",
                 "Haryana", "Himachal Pradesh", "Jammu and Kashmir",
                 "Jharkhand", "Karnataka", "Kerala", "Lakshadweep",
                 "Madhya Pradesh", "Maharashtra", "Manipur", "Meghalaya",
                 "Mizoram", "Nagaland", "Orissa", "Pondicherry",
                 "Punjab", "Rajasthan", "Sikkim", "Tamil Nadu",
                 "Tripura", "Uttar Pradesh", "Uttarakhand", "West Bengal"]

NEW_SIGNUPS_RECEIVE_AUTHENTICATION_CREDENTIALS = false
EVENTABLE_MODELS    = ['manifest','attached_vehicle','lr', 'request', 'challan', 'quote', 'proposal_request', 'procurement_request', 'shipper', 'service_provider', 'contract', 'vehicle', 'invoice', 'quote_service_provider_response', 'vehicle_order', 'supplementary_service_order', 'internal_order','company','facility','revenue_batch_header','cost_batch_header','revenue_provision_detail','cost_provision_detail','file_upload', 'subscribed_vehicle', 'payment_account', 'ct/task', 'user','payment', 'attachment', 'pod']
REQUESTABLE_MODELS  = ['Manifest', 'Lr', 'TransportOrder', 'Quote', 'Request']
ATTACHABLE_MODELS   = ['lr', 'challan', 'request', 'manifest', 'invoice', 'proposal_request_header', 'manifest','vehicle','driver', 'quote_service_provider_response', 'driver', 'template_master', 'vehicle_order','contract','company', 'supplementary_service_order', 'deps_incident']
CHARGEABLE_MODELS   = ['Lr', 'Challan', 'TransportOrder', 'Response', 'QuoteServiceProviderResponse', 'ProcurementResponse', 'ProposalResponse', 'Invoice', 'Ledger']
MESSAGEABLE_MODELS  = ['lr', 'challan', 'request', 'transport_order', 'user', 'quote', 'proposal_request', 'proposal_response', 'transtech', 'service_provider', 'shipper', 'inventory', 'contract', 'manifest', 'payment','invoice','file_upload','vehicle', 'ct/task', 'payment_account', 'facility','attachment', 'pod']
PERMISSIONED_MODELS = ['Request', 'Contract', 'Response', 'CoordinatePair' ]

GENERIC_TRIP        = 'generic_trip'
VENDOR              = 'vendor'
CUSTOMER            = 'customer'
INTERNAL            = 'internal' 
MEDIATOR            = 'mediator'
GENERAL_CONTRACT    = 'general'
CONSUMER_COMPANY    = 'CONSUMER'
DELIVERIES          = 'deliveries'
CONSIGNMENTS        = 'consignments'
UNIT                = 'Unit'
DAYS                = 'Day'
KMS                 = 'Kms'
HOURS               = 'Hours'
PERCENTAGE          = 'Percentage'
ABSOLUTE            = 'Absolute'
ADDITIONAL_STOPS    = 'Addnl Stop'
ADDITIONAL_KMS      = 'Addnl Km'
PER_LR              = 'Per LR'
TRUCK               = 'Truck'
TASK                = 'Task'

FACILITY                              = 'Facility'
PRODUCT                               = 'Product'
ADJUSTMENT_REASON_CODE                = 'AdjustmentReasonCode'
RESPONSE_REJECT_REASON_CODE           = 'ResponseRejectReasonCode'
HOLD                                  = 'Hold'
VEHICLE_BLACKLIST                     = 'VehicleBlacklist'
SHIPX_MESSAGE_TYPE_LIST               = 'ShipxMessageTypeList'
USER_ALLOWED_SHIPX_MESSAGE_TYPE_LIST  = 'UserAllowedShipxMessageTypeList'
DELIVERY_EXCEPTION_REASON_CODE        = 'DeliveryExceptionCode'
EXTERNAL_REASON_FOR_DELAY             = 'ExternalReasonForDelay'
REASON_FOR_PICKUP_ATTEMPT             = 'ReasonForPickupAttempt'
REASON_FOR_DELAY                      = 'ReasonForDelay'
PUT_ON_HOLD                           = 'PutOnHold'
REMOVE_FROM_HOLD                      = 'RemoveFromHold'
REASON_FOR_CANCELING                  = 'ReasonForCanceling'
REASON_FOR_CANCEL_REQUEST             = 'ReasonForCancelRequest'
DELIVERYREFERENCE_TYPE1               = 'DeliveryReferenceType1'
DELIVERYREFERENCE_TYPE2               = 'DeliveryReferenceType2'
FUEL_LOCATION                         = 'FuelLocation'
STORAGE_CODE                          = 'StorageCode'
RATING_CATEGORY                       = 'RatingCategory'
CHECK_DIGIT_ALGO                      = 'CheckDigitAlgorithm'
TRIP_TYPE                             = 'TripType'
OVERRIDE_INVOICE_SERVICE              = 'OverrideInvoiceService'
REASON_FOR_CANCEL_INVOICE             = 'ReasonForCancelInvoice'
EWAY_BILL_PROCESS_EXEMPT_REASON       = 'EwayBillProcessExemptReason'
CHALLAN                               = 'Challan'
LR                                    = 'Lr'
COST_CENTER                           = 'CostCenter'
CATEGORY_CODES_LIST = [PRODUCT, FACILITY, ADJUSTMENT_REASON_CODE, RESPONSE_REJECT_REASON_CODE, HOLD, VEHICLE_BLACKLIST, SHIPX_MESSAGE_TYPE_LIST, USER_ALLOWED_SHIPX_MESSAGE_TYPE_LIST,
                       DELIVERY_EXCEPTION_REASON_CODE, EXTERNAL_REASON_FOR_DELAY, REASON_FOR_DELAY, REASON_FOR_PICKUP_ATTEMPT, FUEL_LOCATION, STORAGE_CODE, RATING_CATEGORY]
IMAGE_CONTENT_TYPES = ["image/jpeg", "image/pjpeg", "image/png", "image/x-png", "image/gif"]
PDF                 = 'application/pdf'
DOC                 = 'application/msword'
CSV_TYPE            = 'text/csv'
ODS_TYPE            = 'application/vnd.oasis.opendocument.spreadsheet'
XLS_TYPE            = 'application/vnd.ms-excel'
XLSX_TYPE           = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'

UPLOAD_CONTENT_TYPES = [CSV_TYPE, ODS_TYPE, XLS_TYPE, XLSX_TYPE]

SHIP_FROM           = :ship_from
SHIP_TO             = :ship_to

CSV_FORMAT          = 'csv_format'
XLS_FORMAT          = 'xls_format'
HTML_FORMAT         = 'html_format'
SEND_REPORT         = 'send_report'
SAVE_REPORT         = 'save_report'

DEFAULT_REGION_RADIUS = 1

PAGE_TITLE          = "Transportation Management Solution: Collaborative Freight Exchange"

PRIMARY             = 'primary'
SECONDARY           = 'secondary'
INCLUDE_SELF        = true

INBOX               = 'inbox'
OUTBOX              = 'outbox'

REPORT_DATE_RANGE   = 32
LOW_DATE            = Time.parse("2001-01-01")


SMS                 = 'sms'
EMAIL               = 'email'
SHIPX_MESSAGE       = 'shipx_message'
OUTBOUND_API        = 'api'
CUSTOM_NOTIFY       = 'custom'
SHIPX_PRINT         = 'print'
SHIPX_EXPORT        = 'export'
TERM                = 'term'
API                 = 'api'
ANDROID_TEMPLATE    = 'android_template'

SHIPX_SMS_KEY       = '9f5563728cc35f94b6006190dac626fa6a247ef95ec7'

PART_LOAD_CONSIGNMENT_WEIGHT_IN_KGS  = 3000

READ                = 0b000001
WRITE               = 0b000010
DESTROY             = 0b000100
ADD                 = 0b001000
ADD_CHILDREN        = 0b010000

READ_WRITE    = READ | WRITE
MANAGE        = READ | WRITE | DESTROY | ADD

# Global Roles begin
COMPANY_CONSIGNOR        = 2**0
COMPANY_CONSIGNEE        = 2**1
COMPANY_REQUESTER        = 2**2
COMPANY_CREATOR          = 2**3
COMPANY_MEDIATOR         = 2**4
COMPANY_SERVICE_PROVIDER = 2**5
COMPANY_CUSTOMER         = COMPANY_REQUESTER
COMPANY_VENDOR           = COMPANY_SERVICE_PROVIDER
COMPANY_CUSTOMERS        = [COMPANY_CONSIGNOR, COMPANY_CONSIGNEE, COMPANY_REQUESTER]
COMPANY_ROLES_LITERAL    = {  COMPANY_CONSIGNOR => :consignor,
                          COMPANY_CONSIGNEE => :consignee ,
                          COMPANY_REQUESTER => :requester ,
                          COMPANY_CREATOR   => :creator ,
                          COMPANY_MEDIATOR  => :mediator ,
                          COMPANY_SERVICE_PROVIDER => :service_provider }


FACILITY_ORIGIN          = 2**0
FACILITY_DESTINATION     = 2**1
FACILITY_CREATED         = 2**2
FACILITY_ROLES_LITERAL   ={ FACILITY_ORIGIN => :origin_facility, 
                          FACILITY_DESTINATION => :destination_facility, 
                          FACILITY_CREATED => :creation_facility }

# Global Roles end

LOG_MEMORY_USAGE         = false
LOG_PID_INFO             = true
DEFAULT_SEARCH_PAGE_SIZE = 100
DEFAULT_BULK_UNLOAD_SIZE = 50


BASE_COUNTRY              = 'India'

BASE_LAT_LNG             = BASE_COUNTRY == 'Australia' ? [-24.994167,134.866944] : [21.50, 80.00]

DATE_RANGE_OPTIONS_NOT_FUTURE = ['date_range', 'yesterday' , 'today' , 'last_week', 'this_week', 'last_month', 'this_month','last_30_days']

DATE_RANGE_OPTIONS_FOR_SUMMARY = ['date_range','this_week','this_month', 'last_week', 'last_month','last_30_days']

DATE_RANGE_OPTIONS    = ['date_range', 'yesterday' , 'today' ,'tomorrow', 'last_week', 'this_week', 'next_week', 'last_month', 'this_month', 'next_month','last_30_days']
SORT_SEQUENCE_OPTIONS = ['asc', 'desc']

VEHICLE_AVAILABILITY_RADIUS = 100

RATEABLE_CHARGE      = 'rateable_charge'
RATEABLE_CONTENTS    = 'rateable_contents'

ALLOW_DRAFT_CONSIGNMENT = false

DELAYED_JOB_NOTIFICATION_NUMBERS = %w(9900036230) 
SYSTEM_PRIVILEGE_GROUP_ID   = 0
SYSTEM_PRIVILEGE_GROUP_NAME = 'SUPER USER'

COMPANY_CATALOG_MAP = {}
WORK_SLOT_BEGIN_HOUR, WORK_SLOT_END_HOUR = [9, 21] # 9am to 9pm

# hack for Rails 23.1
RAILS_ROOT = Rails.root

LANE_CLASS_PRIORITY = {
                        single_point: 'A',
                        list_of_pins: 'B',
                        city_with_radius: 'C',
                        city_with_no_radius: 'D',
                        state_with_radius: 'E',
                        state_with_no_radius: 'F',
                        basic_radius: 'G'
                      }

SERVICE_PROVIDER = 'service_provider'
SERVICE_USER = 'service_user'
SHIPPER = 'shipper'
COMPANY_ROLES = [SERVICE_PROVIDER, SERVICE_USER, SHIPPER]
EXTENSION_POINTS = ['after_quote_creation', 'shipper_challan_dispatch', 'shipper_invoice_submit', 'service_provider_invoice_submit', 'validate_lr_on_create', 'manifest_extended_properties','lr_extended_properties', 'lr_analytics_refs', 'challan_analytics_refs', 'shipper_extended_properties']
VALIDATE_COMMA_SEPARATED_EMAIL_IDS= '^(([a-zA-Z0-9_\-\.]+)@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.)|(([a-zA-Z0-9\-]+\.)+))([a-zA-Z]{2,4}|[0-9]{1,3})(\]?)(\s*,\s*|\s*$))*$'
EXCLUDE_FIELDS_IN_API = [:creator_id, :updater_id, :created_at, :updated_at]
THROUGH_API = "API"
THROUGH_IMPORT = "Import"
THROUGH_UI = "UI"
HUB_COMPANY = "Hub_Company"
SUBSCRIBED_VENDORS   = "subscribed_vendors"
SUBSCRIBED_CUSTOMERS = "subscribed_customers"
