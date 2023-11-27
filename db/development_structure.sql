CREATE TABLE `acts_as_xapian_jobs` (
  `id` int(11) NOT NULL auto_increment,
  `model` varchar(255) NOT NULL,
  `model_id` int(11) NOT NULL,
  `action` varchar(255) NOT NULL,
  PRIMARY KEY  (`id`),
  UNIQUE KEY `index_acts_as_xapian_jobs_on_model_and_model_id` (`model`,`model_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `attachments` (
  `id` int(11) NOT NULL auto_increment,
  `document_file_name` varchar(255) default NULL,
  `document_content_type` varchar(255) default NULL,
  `document_file_size` int(11) default NULL,
  `document_updated_at` datetime default NULL,
  `document_type` varchar(255) default NULL,
  `attachable_id` int(11) default NULL,
  `attachable_type` varchar(255) default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `audits` (
  `id` int(11) NOT NULL auto_increment,
  `auditable_id` int(11) default NULL,
  `auditable_type` varchar(255) default NULL,
  `user_id` int(11) default NULL,
  `user_type` varchar(255) default NULL,
  `username` varchar(255) default NULL,
  `action` varchar(255) default NULL,
  `changes` text,
  `comment` varchar(255) default NULL,
  `version` int(11) default '0',
  `created_at` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `auditable_index` (`auditable_id`,`auditable_type`),
  KEY `index_audits_on_created_at` (`created_at`),
  KEY `user_index` (`user_id`,`user_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `cities` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `state` varchar(255) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_cities_on_name` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=3356 DEFAULT CHARSET=utf8;

CREATE TABLE `companies` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(40) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `type` varchar(255) default NULL,
  `tt_marketing_channel` varchar(20) default NULL,
  `terms_and_conditions` tinyint(1) default NULL,
  `state` varchar(10) default 'created',
  `website` varchar(255) default NULL,
  `is_booking_agent` tinyint(1) default NULL,
  `frequency_of_shipping` varchar(255) default NULL,
  `show_names` tinyint(1) default '0',
  PRIMARY KEY  (`id`),
  KEY `index_companies_on_id` (`id`),
  KEY `index_companies_on_type` (`type`)
) ENGINE=InnoDB AUTO_INCREMENT=19 DEFAULT CHARSET=utf8;

CREATE TABLE `company_relations` (
  `id` int(11) NOT NULL auto_increment,
  `first_company_id` int(11) default NULL,
  `second_company_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_company_relations_on_first_company_id` (`first_company_id`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8;

CREATE TABLE `consignment_contents` (
  `id` int(11) NOT NULL auto_increment,
  `description` varchar(255) default NULL,
  `units` int(11) default NULL,
  `unit_type` varchar(255) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `quote_id` int(11) default NULL,
  `length` varchar(255) default NULL,
  `width` varchar(255) default NULL,
  `height` varchar(255) default NULL,
  `dimensional_weight` float default NULL,
  `dimensional_uom` varchar(255) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_consignment_contents_on_quote_id` (`quote_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `coordinates` (
  `id` int(11) NOT NULL auto_increment,
  `address_line1` varchar(60) default NULL,
  `address_line2` varchar(60) default NULL,
  `address_line3` varchar(60) default NULL,
  `city` varchar(20) default NULL,
  `state` varchar(20) default NULL,
  `pin` varchar(8) default NULL,
  `lat` decimal(10,8) default NULL,
  `lng` decimal(10,8) default NULL,
  `district` varchar(35) default NULL,
  `coordinatable_id` int(11) default NULL,
  `coordinatable_type` varchar(100) default NULL,
  `coordinatable_sub_type` varchar(50) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_coordinates_on_coordinatable_id_and_coordinatable_type` (`coordinatable_id`,`coordinatable_type`)
) ENGINE=InnoDB AUTO_INCREMENT=54 DEFAULT CHARSET=utf8;

CREATE TABLE `delayed_jobs` (
  `id` int(11) NOT NULL auto_increment,
  `priority` int(11) default '0',
  `attempts` int(11) default '0',
  `handler` text,
  `last_error` text,
  `run_at` datetime default NULL,
  `locked_at` datetime default NULL,
  `failed_at` datetime default NULL,
  `locked_by` varchar(255) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8;

CREATE TABLE `drivers` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(100) default NULL,
  `mobile_number` varchar(20) default NULL,
  `license` varchar(255) default NULL,
  `licensecopy_file_name` varchar(255) default NULL,
  `licensecopy_content_type` varchar(255) default NULL,
  `licensecopy_file_size` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `events` (
  `id` int(11) NOT NULL auto_increment,
  `eventable_type` varchar(255) default NULL,
  `eventable_id` int(11) default NULL,
  `description` varchar(255) default NULL,
  `event_severity` varchar(255) default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `event_type` varchar(50) default NULL,
  `reported_by` varchar(100) default NULL,
  `event_location` varchar(100) default NULL,
  `occurred_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `facilities` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `phone_number` varchar(255) default NULL,
  `company_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `address_line1` varchar(60) default NULL,
  `address_line2` varchar(60) default NULL,
  `address_line3` varchar(60) default NULL,
  `city` varchar(50) default NULL,
  `state` varchar(20) default NULL,
  `pin` varchar(8) default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `fax_number` varchar(20) default NULL,
  `is_primary` tinyint(1) default NULL,
  `is_address_book` tinyint(1) default NULL,
  `is_ship_to_address` tinyint(1) default '0',
  `is_ship_from_address` tinyint(1) default '0',
  `primary_user_id` int(11) default NULL,
  `is_booking_address` tinyint(1) default '0',
  PRIMARY KEY  (`id`),
  KEY `index_facilities_on_city` (`city`),
  KEY `index_facilities_on_company_id_and_city` (`company_id`,`city`),
  KEY `index_facilities_on_company_id` (`company_id`)
) ENGINE=InnoDB AUTO_INCREMENT=42 DEFAULT CHARSET=utf8;

CREATE TABLE `facilities_users` (
  `id` int(11) NOT NULL auto_increment,
  `facility_id` int(11) default NULL,
  `user_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=55 DEFAULT CHARSET=utf8;

CREATE TABLE `hubs` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8;

CREATE TABLE `lane_services` (
  `id` int(11) NOT NULL auto_increment,
  `lane_id` int(11) default NULL,
  `min_charges` float default NULL,
  `fixed_charges_per_wt_unit` float default NULL,
  `forward_transportation_charges_per_wt_unit` float default NULL,
  `reverse_transportation_charges_per_wt_unit` float default NULL,
  `wt_unit` varchar(255) default NULL,
  `rating_rule_logic` text,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `period_id` int(11) default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `lanes` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `service_provider_id` int(11) default NULL,
  `origin_coordinate_id` int(11) default NULL,
  `destination_coordinate_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8;

CREATE TABLE `lr_contents` (
  `id` int(11) NOT NULL auto_increment,
  `lr_id` int(11) default NULL,
  `product_name` varchar(255) default NULL,
  `units` int(11) default NULL,
  `uom` varchar(20) default NULL,
  `length` varchar(10) default NULL,
  `width` varchar(10) default NULL,
  `height` varchar(10) default NULL,
  `units_delivered` int(11) default NULL,
  `units_damaged` int(11) default NULL,
  `units_short` int(11) default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `unit_type` varchar(20) default NULL,
  `is_delivered` tinyint(1) default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `lrs` (
  `id` int(11) NOT NULL auto_increment,
  `number` varchar(50) default NULL,
  `is_full_load` tinyint(1) default NULL,
  `notes` text,
  `quote_service_provider_response_id` int(11) default NULL,
  `service_provider_pickup_contact_id` int(11) default NULL,
  `service_provider_delivery_contact_id` int(11) default NULL,
  `vehicle_id` int(11) default NULL,
  `driver1_id` int(11) default NULL,
  `driver2_id` int(11) default NULL,
  `loading_supervisor_id` int(11) default NULL,
  `pickup_reported_by` varchar(100) default NULL,
  `vehicle_arrived_at` datetime default NULL,
  `loading_finished_at` datetime default NULL,
  `total_weight` float default NULL,
  `pickup_notes` text,
  `pickup_location` varchar(100) default NULL,
  `delivered_by_driver_id` int(11) default NULL,
  `delivered_by_vehicle_id` int(11) default NULL,
  `delivered_at_location` varchar(100) default NULL,
  `is_damaged` tinyint(1) default NULL,
  `is_shortage` tinyint(1) default NULL,
  `delivery_notes` text,
  `delivered_to_contact_name` varchar(100) default NULL,
  `delivery_reported_by` varchar(100) default NULL,
  `delivered_at` datetime default NULL,
  `vehicle_arrived_at_destination_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `quote_id` int(11) default NULL,
  `state` varchar(20) default NULL,
  `consignor_address_id` int(11) default NULL,
  `consignee_address_id` int(11) default NULL,
  `is_pickup_from_door` tinyint(1) default NULL,
  `is_drop_to_door` tinyint(1) default NULL,
  `weight` float default NULL,
  `weight_measure` varchar(255) default NULL,
  `payment_mode` varchar(255) default NULL,
  `truck_category_id` int(11) default NULL,
  `serving_facility_at_origin_id` int(11) default NULL,
  `serving_facility_at_destination_id` int(11) default NULL,
  `base_charge` float default NULL,
  `gc_or_lr_charge` float default NULL,
  `service_charge` float default NULL,
  `total_charge` float default NULL,
  `service_provider_id` int(11) default NULL,
  `distance` float default NULL,
  `consignor_company_id` int(11) default NULL,
  `consignor_company_name` varchar(150) default NULL,
  `consignor_address_line1` varchar(100) default NULL,
  `consignor_address_line2` varchar(100) default NULL,
  `consignor_city` varchar(50) default NULL,
  `consignor_state` varchar(30) default NULL,
  `consignor_pin` varchar(8) default NULL,
  `consignor_name` varchar(100) default NULL,
  `consignor_email` varchar(50) default NULL,
  `consignor_phone` varchar(20) default NULL,
  `consignee_company_id` int(11) default NULL,
  `consignee_company_name` varchar(150) default NULL,
  `consignee_address_line1` varchar(100) default NULL,
  `consignee_address_line2` varchar(100) default NULL,
  `consignee_city` varchar(50) default NULL,
  `consignee_state` varchar(30) default NULL,
  `consignee_pin` varchar(8) default NULL,
  `consignee_name` varchar(100) default NULL,
  `consignee_email` varchar(50) default NULL,
  `consignee_phone` varchar(20) default NULL,
  `shipper_id` int(11) default NULL,
  `consignor_address_line3` varchar(50) default NULL,
  `consignee_address_line3` varchar(50) default NULL,
  `is_pickup_recorded` tinyint(1) default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `message_details` (
  `id` int(11) NOT NULL auto_increment,
  `subject` varchar(255) default NULL,
  `body` text,
  `message_type` varchar(10) default 'USER',
  `messageable_type` varchar(255) default NULL,
  `messageable_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `sent_message_id` int(11) default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `periods` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `start_date` date default NULL,
  `end_date` date default NULL,
  `provided_service_option_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8;

CREATE TABLE `pin_codes` (
  `id` int(11) NOT NULL auto_increment,
  `code` varchar(255) default NULL,
  `name` varchar(255) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `taluk` varchar(50) default NULL,
  `district` varchar(50) default NULL,
  `state` varchar(35) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_pin_codes_on_code_and_name` (`code`,`name`),
  KEY `index_pin_codes_on_code` (`code`),
  KEY `index_pin_codes_on_name` (`name`),
  KEY `index_pin_codes_on_state` (`state`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `products` (
  `id` int(11) NOT NULL auto_increment,
  `shipper_id` int(11) default NULL,
  `name` varchar(255) default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `provided_service_options` (
  `id` int(11) NOT NULL auto_increment,
  `provided_service_id` int(11) default NULL,
  `service_option_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8;

CREATE TABLE `provided_services` (
  `id` int(11) NOT NULL auto_increment,
  `service_provider_id` int(11) default NULL,
  `service_id` int(11) default NULL,
  `min_weight` float default NULL,
  `max_weight` float default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_provided_services_on_service_provider_id` (`service_provider_id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8;

CREATE TABLE `quote_response_line_items` (
  `id` int(11) NOT NULL auto_increment,
  `description` varchar(255) default NULL,
  `applicable_tax_rate` float default NULL,
  `units` float default NULL,
  `total_charge` float default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `quote_service_provider_response_id` int(11) default NULL,
  `unit_charge` float default NULL,
  `currency` varchar(20) default 'INR',
  `unit_measure` varchar(10) default NULL,
  PRIMARY KEY  (`id`),
  KEY `by_service_provider_response_and_description` (`quote_service_provider_response_id`,`description`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `quote_service_provider_responses` (
  `id` int(11) NOT NULL auto_increment,
  `quote_id` int(11) default NULL,
  `service_provider_id` int(11) default NULL,
  `total` float default NULL,
  `pickup_at` datetime default NULL,
  `delivery_at` datetime default NULL,
  `status` varchar(255) default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `terms_and_conditions` text,
  `route_description` text,
  `option_number` int(11) default NULL,
  `is_booked` tinyint(1) default '0',
  `transit_time` varchar(255) default NULL,
  `number_of_stops` varchar(255) default NULL,
  `routing_information` varchar(255) default NULL,
  `serving_facility_id` int(11) default NULL,
  `shipx_commission` int(11) default NULL,
  `additional_notes` text,
  `is_service_tax_included` tinyint(1) default '0',
  `type_of_truck` varchar(255) default NULL,
  `free_detention_time` varchar(255) default NULL,
  `detention_charge` varchar(100) default NULL,
  `is_transhipment_with_other_consignment` tinyint(1) default '0',
  `is_exclusive_of_hamali_charges` tinyint(1) default '1',
  `fohv_percentage` float default NULL,
  `expires_at` datetime default NULL,
  `is_full_load_response` tinyint(1) default NULL,
  `number_of_trucks_suggested` int(11) default NULL,
  `unit_for_rate_calculation` varchar(10) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_quote_service_provider_responses_on_quote_id` (`quote_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `quotes` (
  `id` int(11) NOT NULL auto_increment,
  `shipper_id` int(11) default NULL,
  `origin_facility_id` int(11) default NULL,
  `destination_facility_id` int(11) default NULL,
  `is_pickup_from_door` tinyint(1) default NULL,
  `is_drop_to_door` tinyint(1) default NULL,
  `pickup_requested_at` datetime default NULL,
  `delivery_requested_at` datetime default NULL,
  `status` varchar(255) default NULL,
  `mode` varchar(255) default NULL,
  `expires_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `weight_measure` varchar(10) default NULL,
  `saved_by_id` int(11) default NULL,
  `volumetric_weight` float default NULL,
  `pickup_pin_code_id` int(11) default NULL,
  `drop_pin_code_id` int(11) default NULL,
  `weight` float default NULL,
  `is_rfq` tinyint(1) default NULL,
  `pickup_area` varchar(255) default NULL,
  `delivery_area` varchar(255) default NULL,
  `payment_mode` varchar(255) default NULL,
  `additional_notes` varchar(255) default NULL,
  `additional_email` varchar(255) default NULL,
  `consignment_value` int(11) default NULL,
  `is_submitted` tinyint(1) default '0',
  `additional_mobile` varchar(20) default NULL,
  `is_booked` tinyint(1) default '0',
  `is_insurance_required` tinyint(1) default '0',
  `consignee_company_name` varchar(255) default NULL,
  `origin_input` varchar(255) default NULL,
  `destination_input` varchar(255) default NULL,
  `consignor_user_id` int(11) default NULL,
  `consignee_user_id` int(11) default NULL,
  `consignor_company_name` varchar(255) default NULL,
  `creator_shipper_facility_id` int(11) default NULL,
  `product_category` varchar(255) default NULL,
  `is_full_load` tinyint(1) default '0',
  `truck_size` varchar(20) default NULL,
  `truck_type` varchar(25) default NULL,
  `number_of_trucks_required` int(11) default NULL,
  `is_gps_tracking_required` tinyint(1) default '0',
  `is_at_shipper_risk` tinyint(1) default '1',
  `is_consignment_insured` tinyint(1) default '0',
  `ready_for_pickup_at` datetime default NULL,
  `reason_for_closing` int(11) default NULL,
  `reason_for_closing_additional_text` varchar(255) default NULL,
  `new_response_entered_flag` tinyint(1) NOT NULL default '0',
  `truck_type_id` int(11) default NULL,
  `truck_size_id` int(11) default NULL,
  `truck_category_id` int(11) default NULL,
  `distance` int(11) default NULL,
  `o_city_id` int(11) default NULL,
  `d_city_id` int(11) default NULL,
  `origin_coordinate_id` int(11) default NULL,
  `destination_coordinate_id` int(11) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_quotes_on_saved_by_id_and_is_booked` (`saved_by_id`,`is_booked`),
  KEY `index_quotes_on_shipper_id_and_is_rfq` (`shipper_id`,`is_rfq`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `ratings` (
  `id` int(11) NOT NULL auto_increment,
  `service_provider_id` int(11) default NULL,
  `origin` varchar(255) default NULL,
  `destination` varchar(255) default NULL,
  `star` int(11) default NULL,
  `supports_online_tracking` tinyint(1) default '1',
  `supports_pickup` tinyint(1) default '1',
  `supports_delivery` tinyint(1) default '1',
  `free_insurance_limit` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_ratings_on_service_provider_id` (`service_provider_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `received_messages` (
  `id` int(11) NOT NULL auto_increment,
  `message_detail_id` int(11) default NULL,
  `state` varchar(10) default 'created',
  `recipient_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `yanker_id` int(11) default NULL,
  `sms_sent_at` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_received_messages_on_recipient_id_and_state` (`recipient_id`,`state`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `roles` (
  `id` int(11) NOT NULL auto_increment,
  `title` varchar(255) default NULL,
  `user_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `schema_migrations` (
  `version` varchar(255) NOT NULL,
  UNIQUE KEY `unique_schema_migrations` (`version`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `sent_messages` (
  `id` int(11) NOT NULL auto_increment,
  `state` varchar(10) default 'created',
  `sender_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_sent_messages_on_sender_id` (`sender_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `service_options` (
  `id` int(11) NOT NULL auto_increment,
  `service_id` int(11) default NULL,
  `name` varchar(255) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8;

CREATE TABLE `serviced_states` (
  `id` int(11) NOT NULL auto_increment,
  `service_provider_id` int(11) default NULL,
  `state_id` int(11) default NULL,
  `service_type` varchar(20) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_serviced_states_on_service_provider_id` (`service_provider_id`),
  KEY `index_serviced_states_on_state_id` (`state_id`)
) ENGINE=InnoDB AUTO_INCREMENT=36 DEFAULT CHARSET=utf8;

CREATE TABLE `serviced_truck_categories` (
  `id` int(11) NOT NULL auto_increment,
  `service_provider_id` int(11) default NULL,
  `truck_category_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_serviced_truck_categories_on_service_provider_id` (`service_provider_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8;

CREATE TABLE `services` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `is_partial_load` tinyint(1) default NULL,
  `min_weight` float default NULL,
  `max_weight` float default NULL,
  `is_hub_and_spoke` tinyint(1) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8;

CREATE TABLE `simple_captcha_data` (
  `id` int(11) NOT NULL auto_increment,
  `key` varchar(40) default NULL,
  `value` varchar(6) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

CREATE TABLE `states` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_states_on_id` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=36 DEFAULT CHARSET=utf8;

CREATE TABLE `truck_categories` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `truck_size_id` int(11) default NULL,
  `truck_type_id` int(11) default NULL,
  `max_weight` float default NULL,
  `pct_weight_tolerance` float default NULL,
  `max_volume` float default NULL,
  `pct_volume_tolerance` float default NULL,
  `max_length` float default NULL,
  `max_width` float default NULL,
  `max_height` float default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`),
  KEY `index_truck_categories_on_id` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8;

CREATE TABLE `truck_sizes` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8;

CREATE TABLE `truck_types` (
  `id` int(11) NOT NULL auto_increment,
  `name` varchar(255) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8;

CREATE TABLE `users` (
  `id` int(11) NOT NULL auto_increment,
  `login` varchar(255) default NULL,
  `email` varchar(255) default NULL,
  `crypted_password` varchar(40) default NULL,
  `salt` varchar(40) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  `remember_token` varchar(255) default NULL,
  `remember_token_expires_at` datetime default NULL,
  `name` varchar(40) default NULL,
  `mobile_number` varchar(20) default NULL,
  `facility_id` int(11) default NULL,
  `fax_number` varchar(20) default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `is_management` tinyint(1) default NULL,
  `designation` varchar(10) default NULL,
  `filter` varchar(255) default NULL,
  `copy_email` tinyint(1) default '0',
  `copy_sms` tinyint(1) default '0',
  PRIMARY KEY  (`id`),
  KEY `index_users_on_email` (`email`),
  KEY `index_users_on_facility_id` (`facility_id`),
  KEY `index_users_on_login` (`login`)
) ENGINE=InnoDB AUTO_INCREMENT=60 DEFAULT CHARSET=utf8;

CREATE TABLE `vehicles` (
  `id` int(11) NOT NULL auto_increment,
  `registration_number` varchar(20) default NULL,
  `owners_name` varchar(100) default NULL,
  `permit_number` varchar(50) default NULL,
  `chasis_number` varchar(50) default NULL,
  `insurance_number` varchar(50) default NULL,
  `insurancecopy_file_name` varchar(255) default NULL,
  `insurancecopy_content_type` varchar(255) default NULL,
  `insurancecopy_file_size` int(11) default NULL,
  `rcbookcopy_file_name` varchar(255) default NULL,
  `rcbookcopy_content_type` varchar(255) default NULL,
  `rcbookcopy_file_size` int(11) default NULL,
  `vehicle_category` varchar(255) default NULL,
  `creator_id` int(11) default NULL,
  `updater_id` int(11) default NULL,
  `created_at` datetime default NULL,
  `updated_at` datetime default NULL,
  PRIMARY KEY  (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;

INSERT INTO schema_migrations (version) VALUES ('20081202060759');

INSERT INTO schema_migrations (version) VALUES ('20081208084112');

INSERT INTO schema_migrations (version) VALUES ('20081208084219');

INSERT INTO schema_migrations (version) VALUES ('20081208090634');

INSERT INTO schema_migrations (version) VALUES ('20081208091035');

INSERT INTO schema_migrations (version) VALUES ('20081208091228');

INSERT INTO schema_migrations (version) VALUES ('20081208091659');

INSERT INTO schema_migrations (version) VALUES ('20081208092009');

INSERT INTO schema_migrations (version) VALUES ('20081208092117');

INSERT INTO schema_migrations (version) VALUES ('20081208092213');

INSERT INTO schema_migrations (version) VALUES ('20081208092634');

INSERT INTO schema_migrations (version) VALUES ('20081208093427');

INSERT INTO schema_migrations (version) VALUES ('20081208093658');

INSERT INTO schema_migrations (version) VALUES ('20081208102102');

INSERT INTO schema_migrations (version) VALUES ('20081208105808');

INSERT INTO schema_migrations (version) VALUES ('20081209034625');

INSERT INTO schema_migrations (version) VALUES ('20081210092232');

INSERT INTO schema_migrations (version) VALUES ('20081212044257');

INSERT INTO schema_migrations (version) VALUES ('20081218052047');

INSERT INTO schema_migrations (version) VALUES ('20081218114611');

INSERT INTO schema_migrations (version) VALUES ('20081219053909');

INSERT INTO schema_migrations (version) VALUES ('20081219053920');

INSERT INTO schema_migrations (version) VALUES ('20081219062138');

INSERT INTO schema_migrations (version) VALUES ('20081221071429');

INSERT INTO schema_migrations (version) VALUES ('20081222062930');

INSERT INTO schema_migrations (version) VALUES ('20081222163938');

INSERT INTO schema_migrations (version) VALUES ('20081222165044');

INSERT INTO schema_migrations (version) VALUES ('20081222172434');

INSERT INTO schema_migrations (version) VALUES ('20081225034439');

INSERT INTO schema_migrations (version) VALUES ('20081226051001');

INSERT INTO schema_migrations (version) VALUES ('20081226134158');

INSERT INTO schema_migrations (version) VALUES ('20081227044810');

INSERT INTO schema_migrations (version) VALUES ('20081227045358');

INSERT INTO schema_migrations (version) VALUES ('20081227074749');

INSERT INTO schema_migrations (version) VALUES ('20081227075744');

INSERT INTO schema_migrations (version) VALUES ('20081227083254');

INSERT INTO schema_migrations (version) VALUES ('20081229073618');

INSERT INTO schema_migrations (version) VALUES ('20081230061047');

INSERT INTO schema_migrations (version) VALUES ('20081230064803');

INSERT INTO schema_migrations (version) VALUES ('20081230113607');

INSERT INTO schema_migrations (version) VALUES ('20081230115230');

INSERT INTO schema_migrations (version) VALUES ('20081230121343');

INSERT INTO schema_migrations (version) VALUES ('20081231035009');

INSERT INTO schema_migrations (version) VALUES ('20081231191605');

INSERT INTO schema_migrations (version) VALUES ('20090105122244');

INSERT INTO schema_migrations (version) VALUES ('20090105180657');

INSERT INTO schema_migrations (version) VALUES ('20090105195920');

INSERT INTO schema_migrations (version) VALUES ('20090107094558');

INSERT INTO schema_migrations (version) VALUES ('20090107094606');

INSERT INTO schema_migrations (version) VALUES ('20090107173638');

INSERT INTO schema_migrations (version) VALUES ('20090107190213');

INSERT INTO schema_migrations (version) VALUES ('20090108030558');

INSERT INTO schema_migrations (version) VALUES ('20090108030904');

INSERT INTO schema_migrations (version) VALUES ('20090108172834');

INSERT INTO schema_migrations (version) VALUES ('20090109023033');

INSERT INTO schema_migrations (version) VALUES ('20090109023425');

INSERT INTO schema_migrations (version) VALUES ('20090109034855');

INSERT INTO schema_migrations (version) VALUES ('20090128070314');

INSERT INTO schema_migrations (version) VALUES ('20090128070429');

INSERT INTO schema_migrations (version) VALUES ('20090128071555');

INSERT INTO schema_migrations (version) VALUES ('20090128090712');

INSERT INTO schema_migrations (version) VALUES ('20090128092139');

INSERT INTO schema_migrations (version) VALUES ('20090128092809');

INSERT INTO schema_migrations (version) VALUES ('20090128093951');

INSERT INTO schema_migrations (version) VALUES ('20090128095626');

INSERT INTO schema_migrations (version) VALUES ('20090128095846');

INSERT INTO schema_migrations (version) VALUES ('20090128095919');

INSERT INTO schema_migrations (version) VALUES ('20090128101239');

INSERT INTO schema_migrations (version) VALUES ('20090128101252');

INSERT INTO schema_migrations (version) VALUES ('20090128101309');

INSERT INTO schema_migrations (version) VALUES ('20090128103053');

INSERT INTO schema_migrations (version) VALUES ('20090128103126');

INSERT INTO schema_migrations (version) VALUES ('20090128103138');

INSERT INTO schema_migrations (version) VALUES ('20090128103826');

INSERT INTO schema_migrations (version) VALUES ('20090128103838');

INSERT INTO schema_migrations (version) VALUES ('20090128105953');

INSERT INTO schema_migrations (version) VALUES ('20090128112748');

INSERT INTO schema_migrations (version) VALUES ('20090128131046');

INSERT INTO schema_migrations (version) VALUES ('20090128132622');

INSERT INTO schema_migrations (version) VALUES ('20090128133057');

INSERT INTO schema_migrations (version) VALUES ('20090128133552');

INSERT INTO schema_migrations (version) VALUES ('20090129062127');

INSERT INTO schema_migrations (version) VALUES ('20090129141922');

INSERT INTO schema_migrations (version) VALUES ('20090130065423');

INSERT INTO schema_migrations (version) VALUES ('20090130162403');

INSERT INTO schema_migrations (version) VALUES ('20090204073548');

INSERT INTO schema_migrations (version) VALUES ('20090204080805');

INSERT INTO schema_migrations (version) VALUES ('20090204080942');

INSERT INTO schema_migrations (version) VALUES ('20090204081114');

INSERT INTO schema_migrations (version) VALUES ('20090204081142');

INSERT INTO schema_migrations (version) VALUES ('20090204081216');

INSERT INTO schema_migrations (version) VALUES ('20090204081245');

INSERT INTO schema_migrations (version) VALUES ('20090204081305');

INSERT INTO schema_migrations (version) VALUES ('20090204081449');

INSERT INTO schema_migrations (version) VALUES ('20090204081545');

INSERT INTO schema_migrations (version) VALUES ('20090204081820');

INSERT INTO schema_migrations (version) VALUES ('20090204081835');

INSERT INTO schema_migrations (version) VALUES ('20090204081927');

INSERT INTO schema_migrations (version) VALUES ('20090204081941');

INSERT INTO schema_migrations (version) VALUES ('20090204094133');

INSERT INTO schema_migrations (version) VALUES ('20090204140030');

INSERT INTO schema_migrations (version) VALUES ('20090204140405');

INSERT INTO schema_migrations (version) VALUES ('20090204141111');

INSERT INTO schema_migrations (version) VALUES ('20090204141615');

INSERT INTO schema_migrations (version) VALUES ('20090204144442');

INSERT INTO schema_migrations (version) VALUES ('20090204145855');

INSERT INTO schema_migrations (version) VALUES ('20090204151331');

INSERT INTO schema_migrations (version) VALUES ('20090205135236');

INSERT INTO schema_migrations (version) VALUES ('20090205151823');

INSERT INTO schema_migrations (version) VALUES ('20090205162006');

INSERT INTO schema_migrations (version) VALUES ('20090211064821');

INSERT INTO schema_migrations (version) VALUES ('20090211142738');

INSERT INTO schema_migrations (version) VALUES ('20090216094631');

INSERT INTO schema_migrations (version) VALUES ('20090218041015');

INSERT INTO schema_migrations (version) VALUES ('20090218065221');

INSERT INTO schema_migrations (version) VALUES ('20090218074940');

INSERT INTO schema_migrations (version) VALUES ('20090218111512');

INSERT INTO schema_migrations (version) VALUES ('20090218112127');

INSERT INTO schema_migrations (version) VALUES ('20090220082324');

INSERT INTO schema_migrations (version) VALUES ('20090223091155');

INSERT INTO schema_migrations (version) VALUES ('20090223165829');

INSERT INTO schema_migrations (version) VALUES ('20090223170802');

INSERT INTO schema_migrations (version) VALUES ('20090225122155');

INSERT INTO schema_migrations (version) VALUES ('20090225171148');

INSERT INTO schema_migrations (version) VALUES ('20090225172618');

INSERT INTO schema_migrations (version) VALUES ('20090225173027');

INSERT INTO schema_migrations (version) VALUES ('20090225175058');

INSERT INTO schema_migrations (version) VALUES ('20090225175126');

INSERT INTO schema_migrations (version) VALUES ('20090226044317');

INSERT INTO schema_migrations (version) VALUES ('20090226102027');

INSERT INTO schema_migrations (version) VALUES ('20090226124829');

INSERT INTO schema_migrations (version) VALUES ('20090226170450');

INSERT INTO schema_migrations (version) VALUES ('20090226174422');

INSERT INTO schema_migrations (version) VALUES ('20090226185103');

INSERT INTO schema_migrations (version) VALUES ('20090226185608');

INSERT INTO schema_migrations (version) VALUES ('20090226193233');

INSERT INTO schema_migrations (version) VALUES ('20090226194227');

INSERT INTO schema_migrations (version) VALUES ('20090227130127');

INSERT INTO schema_migrations (version) VALUES ('20090304055502');

INSERT INTO schema_migrations (version) VALUES ('20090304070757');

INSERT INTO schema_migrations (version) VALUES ('20090330044630');

INSERT INTO schema_migrations (version) VALUES ('20090409055358');

INSERT INTO schema_migrations (version) VALUES ('20090409060043');

INSERT INTO schema_migrations (version) VALUES ('20090409060426');

INSERT INTO schema_migrations (version) VALUES ('20090409061651');

INSERT INTO schema_migrations (version) VALUES ('20090413052357');

INSERT INTO schema_migrations (version) VALUES ('20090413053143');

INSERT INTO schema_migrations (version) VALUES ('20090413054957');

INSERT INTO schema_migrations (version) VALUES ('20090413055720');

INSERT INTO schema_migrations (version) VALUES ('20090413062848');

INSERT INTO schema_migrations (version) VALUES ('20090416045509');

INSERT INTO schema_migrations (version) VALUES ('20090416055240');

INSERT INTO schema_migrations (version) VALUES ('20090416060759');

INSERT INTO schema_migrations (version) VALUES ('20090417073845');

INSERT INTO schema_migrations (version) VALUES ('20090417073956');

INSERT INTO schema_migrations (version) VALUES ('20090420031010');

INSERT INTO schema_migrations (version) VALUES ('20090420060749');

INSERT INTO schema_migrations (version) VALUES ('20090422071457');

INSERT INTO schema_migrations (version) VALUES ('20090422071710');

INSERT INTO schema_migrations (version) VALUES ('20090422092855');

INSERT INTO schema_migrations (version) VALUES ('20090422094418');

INSERT INTO schema_migrations (version) VALUES ('20090422122105');

INSERT INTO schema_migrations (version) VALUES ('20090423093243');

INSERT INTO schema_migrations (version) VALUES ('20090424091717');

INSERT INTO schema_migrations (version) VALUES ('20090504055439');

INSERT INTO schema_migrations (version) VALUES ('20090505094107');

INSERT INTO schema_migrations (version) VALUES ('20090507065715');

INSERT INTO schema_migrations (version) VALUES ('20090507093816');

INSERT INTO schema_migrations (version) VALUES ('20090512040657');

INSERT INTO schema_migrations (version) VALUES ('20090512041353');

INSERT INTO schema_migrations (version) VALUES ('20090512075322');

INSERT INTO schema_migrations (version) VALUES ('20090513181831');

INSERT INTO schema_migrations (version) VALUES ('20090515103740');

INSERT INTO schema_migrations (version) VALUES ('20090518114223');

INSERT INTO schema_migrations (version) VALUES ('20090519093908');

INSERT INTO schema_migrations (version) VALUES ('20090520100338');

INSERT INTO schema_migrations (version) VALUES ('20090520110430');

INSERT INTO schema_migrations (version) VALUES ('20090521061645');

INSERT INTO schema_migrations (version) VALUES ('20090521164938');

INSERT INTO schema_migrations (version) VALUES ('20090522050900');

INSERT INTO schema_migrations (version) VALUES ('20090522061256');

INSERT INTO schema_migrations (version) VALUES ('20090522071750');

INSERT INTO schema_migrations (version) VALUES ('20090525051615');

INSERT INTO schema_migrations (version) VALUES ('20090528071029');

INSERT INTO schema_migrations (version) VALUES ('20090610070656');

INSERT INTO schema_migrations (version) VALUES ('20090610080931');

INSERT INTO schema_migrations (version) VALUES ('20090618063104');

INSERT INTO schema_migrations (version) VALUES ('20090702110413');

INSERT INTO schema_migrations (version) VALUES ('20090705170750');

INSERT INTO schema_migrations (version) VALUES ('20090707044010');

INSERT INTO schema_migrations (version) VALUES ('20090707095950');

INSERT INTO schema_migrations (version) VALUES ('20090707105849');

INSERT INTO schema_migrations (version) VALUES ('20090710094039');

INSERT INTO schema_migrations (version) VALUES ('20090713045009');

INSERT INTO schema_migrations (version) VALUES ('20090713121744');

INSERT INTO schema_migrations (version) VALUES ('20090715052901');

INSERT INTO schema_migrations (version) VALUES ('20090715080110');

INSERT INTO schema_migrations (version) VALUES ('20090715124826');

INSERT INTO schema_migrations (version) VALUES ('20090717080033');

INSERT INTO schema_migrations (version) VALUES ('20090720092412');

INSERT INTO schema_migrations (version) VALUES ('20090723074150');

INSERT INTO schema_migrations (version) VALUES ('20090727113258');

INSERT INTO schema_migrations (version) VALUES ('20090728122610');

INSERT INTO schema_migrations (version) VALUES ('20090729060159');

INSERT INTO schema_migrations (version) VALUES ('20090730100545');

INSERT INTO schema_migrations (version) VALUES ('20090804080512');

INSERT INTO schema_migrations (version) VALUES ('20090805055655');

INSERT INTO schema_migrations (version) VALUES ('20090805064353');

INSERT INTO schema_migrations (version) VALUES ('20090818103146');

INSERT INTO schema_migrations (version) VALUES ('20090819093525');

INSERT INTO schema_migrations (version) VALUES ('20090821070831');

INSERT INTO schema_migrations (version) VALUES ('20090828133915');

INSERT INTO schema_migrations (version) VALUES ('20091029052025');

INSERT INTO schema_migrations (version) VALUES ('20091030084855');

INSERT INTO schema_migrations (version) VALUES ('20091102112534');

INSERT INTO schema_migrations (version) VALUES ('20091104103152');

INSERT INTO schema_migrations (version) VALUES ('20091110095336');

INSERT INTO schema_migrations (version) VALUES ('20091112110252');

INSERT INTO schema_migrations (version) VALUES ('20091112112654');

INSERT INTO schema_migrations (version) VALUES ('20091112113638');

INSERT INTO schema_migrations (version) VALUES ('20091113062120');

INSERT INTO schema_migrations (version) VALUES ('20091114064729');

INSERT INTO schema_migrations (version) VALUES ('20091114234601');

INSERT INTO schema_migrations (version) VALUES ('20091115122917');

INSERT INTO schema_migrations (version) VALUES ('20091116103741');

INSERT INTO schema_migrations (version) VALUES ('20091118070831');

INSERT INTO schema_migrations (version) VALUES ('20091118122352');

INSERT INTO schema_migrations (version) VALUES ('20091119171851');

INSERT INTO schema_migrations (version) VALUES ('20091119172301');

INSERT INTO schema_migrations (version) VALUES ('20091119172434');

INSERT INTO schema_migrations (version) VALUES ('20091119175127');

INSERT INTO schema_migrations (version) VALUES ('20091120112035');

INSERT INTO schema_migrations (version) VALUES ('20091120120033');

INSERT INTO schema_migrations (version) VALUES ('20091120120252');

INSERT INTO schema_migrations (version) VALUES ('20091124103823');

INSERT INTO schema_migrations (version) VALUES ('20091124153028');

INSERT INTO schema_migrations (version) VALUES ('20091207045058');

INSERT INTO schema_migrations (version) VALUES ('20091208064843');

INSERT INTO schema_migrations (version) VALUES ('20091209114204');

INSERT INTO schema_migrations (version) VALUES ('20091210112433');

INSERT INTO schema_migrations (version) VALUES ('20091217071727');

INSERT INTO schema_migrations (version) VALUES ('20091217111017');

INSERT INTO schema_migrations (version) VALUES ('20091217122208');

INSERT INTO schema_migrations (version) VALUES ('20091221113647');

INSERT INTO schema_migrations (version) VALUES ('20091222083647');

INSERT INTO schema_migrations (version) VALUES ('20091229082326');

INSERT INTO schema_migrations (version) VALUES ('20100108090416');

INSERT INTO schema_migrations (version) VALUES ('20100108095623');

INSERT INTO schema_migrations (version) VALUES ('20100113050020');

INSERT INTO schema_migrations (version) VALUES ('20100115051749');

INSERT INTO schema_migrations (version) VALUES ('20100115070129');

INSERT INTO schema_migrations (version) VALUES ('20100115071257');

INSERT INTO schema_migrations (version) VALUES ('20100115072032');

INSERT INTO schema_migrations (version) VALUES ('20100115075304');

INSERT INTO schema_migrations (version) VALUES ('20100115154023');

INSERT INTO schema_migrations (version) VALUES ('20100118101521');

INSERT INTO schema_migrations (version) VALUES ('20100119075150');

INSERT INTO schema_migrations (version) VALUES ('20100121063040');

INSERT INTO schema_migrations (version) VALUES ('20100122072242');

INSERT INTO schema_migrations (version) VALUES ('20100122105934');

INSERT INTO schema_migrations (version) VALUES ('20100125071625');

INSERT INTO schema_migrations (version) VALUES ('20100127073806');

INSERT INTO schema_migrations (version) VALUES ('20100130084518');

INSERT INTO schema_migrations (version) VALUES ('20100201051620');

INSERT INTO schema_migrations (version) VALUES ('20100203113230');

INSERT INTO schema_migrations (version) VALUES ('20100205090659');

INSERT INTO schema_migrations (version) VALUES ('20100211082358');

INSERT INTO schema_migrations (version) VALUES ('20100303092451');

INSERT INTO schema_migrations (version) VALUES ('20100305093842');

INSERT INTO schema_migrations (version) VALUES ('20100311101719');

INSERT INTO schema_migrations (version) VALUES ('20100312092841');

INSERT INTO schema_migrations (version) VALUES ('20100315102101');

INSERT INTO schema_migrations (version) VALUES ('20100317121336');

INSERT INTO schema_migrations (version) VALUES ('20100319070757');

INSERT INTO schema_migrations (version) VALUES ('20100319122922');

INSERT INTO schema_migrations (version) VALUES ('20100322073822');

INSERT INTO schema_migrations (version) VALUES ('20100322092953');