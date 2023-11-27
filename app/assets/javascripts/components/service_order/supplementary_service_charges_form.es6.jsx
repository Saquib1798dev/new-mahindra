class BillViewForm extends React.Component{
	constructor(props)
	{
		super(props);
    
		this.state={
			requests:{
				percentage_unit_types_request:{url:"/uiapi/supplementary_service_orders/get_percentage_unit_types/"},
				foc_reason_code_request:{url:"/uiapi/charges/get_foc_reason_codes/"}
			},
			view: 'view',
			showErrors: false,
			bill_for: this.props.bill_for,
			link_to_invoice_type: this.props.link_to_invoice_type,
			link_to_credit_or_debit_note: this.props.link_to_credit_debit_note_invoice,
			bill: '',
			errors:
			{
				unit_charge: []
			},
			bill_id:'',
			bill_number:'',
			charge_line_items:[],
			addNotesList: [],
			showMore: false,
			percentage_unit_types:[],
			showConfirmationDialog: false,
			delete_line_item_id: '',
			invoice_status : '',
			invoice_id:'',
			contract_name:'',
			payment_mode:'',
			foc_reason_codes_list:[],
			foc_reason_code:'',
      editable: false,
      recomputable: false,
      automatic_charge_computation_required: false,
      isFetching: false
		}
		if(this.state.bill_for === "Customer")
		{
			this.state.requests.supplementary_service_order_bill_request = {url:"/uiapi/supplementary_service_orders/".concat(this.props.service_order_id).concat("/get_customer_supplementary_service_order_bill?bill_id=").concat(this.props.bill_id), id:"get_customer_supplementary_service_order_bill"}
		}
		if(this.state.bill_for === "Vendor")
		{
			this.state.requests.supplementary_service_order_bill_request = {url:"/uiapi/supplementary_service_orders/".concat(this.props.service_order_id).concat("/get_vendor_supplementary_service_order_bill?bill_id=").concat(this.props.bill_id), id:"get_vendor_supplementary_service_order_bill"}
		}
    this.myRef = React.createRef(); 
    this.focus = this.focus.bind(this);
    
		
	}

  focus(){
    
    window.scrollTo(0, this.myRef.current.offsetTop);
  }
  	
	buildChargeLineItemsForState(items)
	{
		const data = [].concat(items);
		let chargeLineItemsArray = [];
		data.sort((a,b)=> a.sequence_number - b.sequence_number).map(item =>
			{
				if(isNaN(parseFloat(item["unit_charge"]))) 
				{
					item["unit_charge"] = 0.0; //making it 0.0 if its not a valid number
				} 
				if (item["is_penalty"] == true && parseFloat(item["unit_charge"]) < 0.0)
				{
					item["unit_charge"] = Math.abs(parseFloat(item["unit_charge"])) 
				}
				chargeLineItemsArray.push({charge_line_item: item, key:Date.now(), updated: false})

		});
		_chargeLineItemsArray = this.props.service_is_credit_or_debit_note ? chargeLineItemsArray.filter(i => !i.charge_line_item.is_tax_line) : chargeLineItemsArray;
		return _chargeLineItemsArray;
	}
	
	setAddNotesArray(items)
	{
		const data = [].concat(items);
		let notesList = [];
		let isoriginalChargeItem ;
		let sorted_data = data.sort((a,b)=> a.sequence_number - b.sequence_number);
    let result = sorted_data.reduce((r, a) => {
        r[a.description] = r[a.description] || [];
        r[a.description].push(a);
        return r;
    }, Object.create(null));
   
    let original_items = []
    for (let [key, value] of Object.entries(result)) {
        original_items.push(`${JSON.stringify(value[0].sequence_number)}`);
    }
  	sorted_data.forEach((item, index)=> 
			{
				isoriginalChargeItem =  (item.sequence_number!=null && original_items.includes(item.sequence_number.toString())) || item.rating_rule_id; 
				notesList.push({addNote: false,
				  editUnitsField: !isoriginalChargeItem && item.unit_measure !== "Absolute", 
					editUnitChargeField: !(item.rating_rule_id && parseFloat(item.unit_charge) > 0.0),
					originalChargeItem:  isoriginalChargeItem,
					minimumChargeApplicable: item.is_minimum_charge,
					maximumChargeApplicable: item["is_maximum_charge?"],
          error: !isoriginalChargeItem && (isNaN(parseFloat(item.unit_charge)) || parseFloat (item.unit_charge) <=0.0) ? 'Unit Charge has to be greater than 0' : ''})});
		return notesList;
	}
 	onActionButtonClick(action)
	{
    switch(action)
    {
      case 'recompute_charges' : this.setState({showConfirmationDialog:true ,view: 'recompute'}); 
        break;
        case 'mark_foc' : this.setState({showConfirmationDialog:true ,view: 'mark_foc'});
        break;
        case 'reverse_foc': this.setState({showConfirmationDialog:true ,view: 'reverse_foc'});
        break;
        case 'revise_charges': this.setState({showConfirmationDialog:true, view: 'revise_charges'});
        break;
        case 'provision_details': this.openNewTabForProvision();
        break;
      default:
		    if(this.state.view === 'view') {
			    this.setState({view: 'edit', showMore: true});
	    	}
	    	if(this.state.view === 'edit') {
			    this.setState({view: 'view', showMore: false, charge_line_items:this.buildChargeLineItemsForState(this.state.bill.charge_line_items), addNotesList: this.setAddNotesArray(this.state.bill.charge_line_items)});
		    }
        break;
    }
		
	}

  openNewTabForProvision(){
		const provisonUrl = "/provision_details?transport_order=" + this.state.bill_id + "&type=" + (this.state.bill_for == "Vendor" ? "Cost" : "Revenue")
    window.open(provisonUrl, "_blank")
  }

	onActionButtonClickInRow(action, index)
	{
		switch(action)
		{
			case 'toggle_add_hide_notes': this.toggleNotes(index);
			break;
			case 'add_charge_line_item': this.addNewChargeLineItem(index);
			break;
			case 'delete_line_item': this.deleteChargeLineItem(index);
			break;
			default:break;
		}
	}
	toggleNotes(index)
	{
  	let addNotesList = this.state.addNotesList;
		addNotesList[index].addNote = !addNotesList[index].addNote;
		this.setState({addNotesList:addNotesList});
	}
	onChangeOfNotes(e,index)
	{
	  let name= e.target.name;
  	let value = e.target.value;
  	
  	// 1. Make a shallow copy of the items
  	let items = [...this.state.charge_line_items];
  	// 2. Make a shallow copy of the item you want to mutate
  	let item = {...items[index]};
  	// 3. Replace the property you're intested in
  	item.charge_line_item[name] = value;
    item["updated"] = true;
  	// 4. Put it back into our array. N.B. we *are* mutating the array here, but that's why we made a copy first
  	items[index] = item;
  	// 5. Set the state to our new copy
  	this.setState({charge_line_items:items});
	}
	onChangeOfFocReasonCode(e)
	{
		let name = e.target.name;
		let value = e.target.value;
		this.setState({foc_reason_code:value})
	}
	onChangeOfInput(e,index)
	{
		
			let name= e.target.name;
    	let value = e.target.value;
    	
    	// 1. Make a shallow copy of the items
    	let items = [...this.state.charge_line_items];
    	let flagList = [...this.state.addNotesList];
    	// 2. Make a shallow copy of the item you want to mutate
    	let item = {...items[index]};
    	let flagItem = {...flagList[index]}
    	// 3. Replace the property you're intested in
      item.charge_line_item[name] = isNaN(value) ? 0.0 : value;
      if(!flagItem.originalChargeItem)
      {
        flagItem["error"] = isNumeric(value) && parseFloat(value) > 0.0 ? '' : 'Unit charge has to be greater than 0.0';
      }
      
          
    	//check if the unit_measure is a %  type, the do the math accordingly
    	let isUnitMeasurePercentVal= this.state.percentage_unit_types.includes(item.charge_line_item["unit_measure"])
    	flagItem["minimumChargeApplicable"] = false; //setting this to false everytime we edit the units or unit charges
      flagItem["maximumChargeApplicable"] = false;
    	let fixed_charge = isNaN(parseFloat(item.charge_line_item["fixed_charge"])) ? 0.0 : parseFloat(item.charge_line_item["fixed_charge"]);
    	
    	let total_charge = isUnitMeasurePercentVal ? (parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])/100 + fixed_charge) :
    						(parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])+fixed_charge) ;
    	total_charge = item.charge_line_item.is_penalty ? total_charge * -1 : total_charge * 1; //taking care of penalties					
    	item.charge_line_item["total_charge"] = isNaN(total_charge) ? 0.0 : (total_charge) ;
    	// 4. Put it back into our array. N.B. we *are* mutating the array here, but that's why we made a copy first
    	item["updated"] = true;
      items[index] = item;
    	flagList[index] = flagItem;
    	// 5. Set the state to our new copy
    	this.setState({charge_line_items:items, addNotesList:flagList, showErrors: false});
	}
  	
	addNewChargeLineItem(index)
	{
		const items = this.state.charge_line_items;
		var newItems = items.slice(0);
		const notesList = this.state.addNotesList;
		var newNotesList = notesList.slice(0);
		
		let item_copied = JSON.parse(JSON.stringify(newItems[index])); //deep cloning the object
		item_copied.charge_line_item.notes= null;
		item_copied.charge_line_item.units = 1.0;
		item_copied.charge_line_item.id = null;
		item_copied.charge_line_item.is_minimum_charge = false;
    item_copied.charge_line_item.unit_charge = 0.0;
    item_copied.charge_line_item.rating_rule_id = null;
    item_copied.charge_line_item.fixed_charge = 0.0;
    item_copied.charge_line_item.sequence_number = null;
    item_copied.charge_line_item.unit_measure ="Absolute";
		item_copied.key = Date.now(); //have to create a unique id
    item_copied.updated = true;
    
		let isUnitMeasurePercentVal= this.state.percentage_unit_types.includes(item_copied.charge_line_item.unit_measure)
		let fixed_charge = 0.0;
		
		let temp_total = isUnitMeasurePercentVal ? (parseFloat(item_copied.charge_line_item.units) * parseFloat(item_copied.charge_line_item.unit_charge) /100 + fixed_charge) : (parseFloat(item_copied.charge_line_item.units) * parseFloat(item_copied.charge_line_item.unit_charge) + fixed_charge);
		
		let total_charge = isNaN(temp_total) ? 0.0 : temp_total;
		
		item_copied.charge_line_item.total_charge = item_copied.charge_line_item.is_penalty ? total_charge * -1 : total_charge * 1;
		
		//adding the item after a specific index
		newItems = addAfter(items,index+1,item_copied);
		let editUnits = false;
		var newAddNoteListItem = {addNote:false, editUnitsField: editUnits, editUnitChargeField:true, originalChargeItem:false, 
			minimumChargeApplicable: false, maximumChargeApplicable: false, error: 'Unit Charge has to be greater than 0' } ;
		
		//adding the addnoteslist after the given item
		newNotesList = addAfter(notesList,index+1, newAddNoteListItem);
		this.setState({charge_line_items: newItems, addNotesList: newNotesList, showErrors:false});
	}

	deleteChargeLineItem(index)
	{
		
		if(this.state.charge_line_items[index].charge_line_item.id != null)
		{
			this.setState({showConfirmationDialog: true, view: "delete", delete_line_item_id:this.state.charge_line_items[index].charge_line_item.id  })
		}
		else{
			this.setState({
    			charge_line_items: this.state.charge_line_items.filter((_, i) => i !== index),
    			addNotesList: this.state.addNotesList.filter((_, i)=> i!== index),
          showErrors:false
  			});
		}
		
	}
	update_charges(charge_line_item_attributes)
	{
		let id = this.state.bill_id;
		let so_id = this.props.service_order_id;
		let supp_service_order_bill = {charge_line_items_attributes:charge_line_item_attributes}
 		let update_charges_request = {url:"/uiapi/charges/update_charges_for_bill?chargeable_type=TransportOrder&chargeable_id=".concat(id), method: "POST", body: null, id: "update_supp_service_order_bill_request"}
  	request = update_charges_request;
  	request.body = {bill: supp_service_order_bill}
  	fetchData = new FetchData(request);
  	this.setState({isFetching:true, isRecomputingCharges: true})
		fetchData.execute()
 		 .then(response => {
    		return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
   		})
   		.then(response => {
  
     		if(response.ok) {
                
      			let bill = response.body.supp_service_order_bill;
       			this.setState({bill: bill, bill_id: bill.id, charge_line_items: this.buildChargeLineItemsForState(bill.charge_line_items),
					                 addNotesList: this.setAddNotesArray(bill.charge_line_items),
                           editable: bill["edit_charge?"] && this.props.canManipulateCharges,recomputable: bill["recompute_charges?"] && this.props.canManipulateCharges, automatic_charge_computation_required: bill["automatic_charge_computation_required?"]});
      			this.setState({view:'view', isFetching:false, isRecomputingCharges: false, showErrors:false});
      			this.props.successfulUpdateOfCharges("Charges updated successfully");
      			
     		} else {
      			
      			let apiErrorMsg = response.body.exception instanceof Array ? convert_exception_array_to_string(Object.values(response.body.exception)) : response.body.exception.message; 
      
      			this.props.unsuccessfulUpdateOfCharges(apiErrorMsg);
      			this.setState({isFetching:false, isRecomputingCharges: false, showErrors:false});

     		}
  		 })
   		.catch(error => {
    
    		console.log(error);
    		this.setState({isFetching:false, showErrors:false});
           
     });
       
	}

  recomputeCharges(e) {
    id = this.state.bill_id;
    recompute_req = {url: "/uiapi/charges/recompute?chargeable_type=TransportOrder&chargeable_id="+id, method: "GET", id: "recompute_charges_request"}
    fetchData = new FetchData(recompute_req);
    this.setState({isFetching:true, isRecomputingCharges:true});
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({body: res, id: response.id, ok: response.ok}))
      })
      .then(response => { 
        if (response.ok) { 
          this.props.successfulUpdateOfCharges(response.body.response.message);
          this.setState({showConfirmationDialog:false ,isFetching: false, isRecomputingCharges: false, view: 'view', showErrors:false});
        } else {
        	let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.props.unsuccessfulUpdateOfCharges(apiErrorMsg);
          this.setState({showConfirmationDialog:false, isFetching: false, isRecomputingCharges: false, view:'view', showErrors:false});
        }
      })
      .catch(error=> {
        console.log(error);
        this.setState({showConfirmationDialog:false, isFetching: false, isRecomputingCharges: false, view: 'view', showErrors:false});
      });

  }
  reverse_foc(e){
  	let id = this.state.bill_id;
  	reverse_foc_request = {url: "/uiapi/charges/reverse_foc?chargeable_type=TransportOrder&chargeable_id=".concat(id), method: "GET", id: "reverse_request"}
  	fetchData = new FetchData(reverse_foc_request);
    this.setState({isFetching:true, isRecomputingCharges: true});
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({body: res, id: response.id, ok: response.ok}))
      })
      .then(response => { 
        if (response.ok) { 
          this.props.successfulUpdateOfCharges(response.body.response.message);
          this.setState({isFetching: false, isRecomputingCharges: false, showConfirmationDialog:false, showErrors:false});
        } else {
        	let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.props.unsuccessfulUpdateOfCharges(apiErrorMsg);
          this.setState({isFetching: false, isRecomputingCharges: false, showConfirmationDialog:false, showErrors:false});
        }
      })
      .catch(error=> {
        console.log(error);
        this.setState({isFetching: false, isRecomputingCharges: false, showConfirmationDialog:false, showErrors:false});
      });
  }
  mark_foc(e){
  	id = this.state.bill_id;
  	mark_foc_request = {url: "/uiapi/charges/mark_foc?chargeable_type=TransportOrder&chargeable_id=".concat(id).concat("&foc_reason_code=").concat(this.state.foc_reason_code), method: "GET", id: "mark_foc_request"}
  	fetchData = new FetchData(mark_foc_request);
    this.setState({isFetching:true, isRecomputingCharges: true});
    fetchData.execute()
      .then(response => {
        return response.json().then(res => ({body: res, id: response.id, ok: response.ok}))
      })
      .then(response => { 
        if (response.ok) { 
          this.props.successfulUpdateOfCharges(response.body.response.message);
          this.setState({isFetching: false, isRecomputingCharges: false, showConfirmationDialog:false, showErrors:false});
        } else {
        	let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
          this.props.unsuccessfulUpdateOfCharges(apiErrorMsg);
          this.setState({isFetching: false, isRecomputingCharges: false, showConfirmationDialog:false, showErrors:false});
        }
      })
      .catch(error=> {
        console.log(error);
        this.setState({isFetching: false, isRecomputingCharges: false, showErrors:false});
      });
  }
  deleteChargeLineItemFromServer(e)
  {
  		e.preventDefault();
  		var delete_line_item_id = this.state.delete_line_item_id;
	
  		var deletedItemIndex = this.state.charge_line_items.findIndex((e)=> {
            return e.charge_line_item.id === delete_line_item_id;
        });
        this.setState({
    			//charge_line_items: this.state.charge_line_items.filter((_, i) => i !== deletedItemIndex),
    			//addNotesList: this.state.addNotesList.filter((_, i)=> i!== deletedItemIndex),
          showErrors:false,
          showConfirmationDialog: false
  			}, () => {
     					this.deleteCharge(delete_line_item_id)
    				});
  }
  deleteCharge(charge_line_id)
  {
   		let id = this.state.bill_id;
			let so_id = this.props.service_order_id;
		
      let delete_charges_request = {url:"/uiapi/charges/delete_charge_for_bill?chargeable_type=TransportOrder&chargeable_id=".concat(id), method: "DELETE", body: null, id: "delete_supp_service_order_bill_charge_request"}
    	request = delete_charges_request;
    	request.body = {charge_line_id: charge_line_id};
    	fetchData = new FetchData(request);
    	this.setState({isFetching:true, isRecomputingCharges: true})
    		fetchData.execute()
     		 .then(response => {
        		return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       		})
       		.then(response => {
      
         		if(response.ok) {
                    
          			let bill = response.body.supp_service_order_bill;
          			this.setState({bill: bill, bill_id: bill.id, charge_line_items: this.buildChargeLineItemsForState(bill.charge_line_items),
							                 addNotesList: this.setAddNotesArray(bill.charge_line_items),
                               editable: bill["edit_charge?"] && this.props.canManipulateCharges, recomputable: bill["recompute_charges?"] && this.props.canManipulateCharges, automatic_charge_computation_required: bill["automatic_charge_computation_required?"]});
          			this.setState({view:"edit", showConfirmationDialog:false, isFetching:false, isRecomputingCharges: false, showErrors:false});
          			this.props.successfulUpdateOfCharges("Charges updated successfully");
          			
         		} else {
          			this.setState({showConfirmationDialog:false, view: "edit", isFetching:false, isRecomputingCharges: false, showErrors:false})
          			let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
           			this.props.unsuccessfulUpdateOfCharges(apiErrorMsg);
         		}
      		 })
       		.catch(error => {
        
        		console.log(error);
        		this.setState({view:"edit", showConfirmationDialog:false, isFetching:false, showErrors:false});
               
       });
        
  }
  validateChargesForm(notesList)
  {
    let valid = true;
    notesList.map(item=>{ item.error.length > 0 && (valid = false)});
    return valid;
  }

	onFormSubmit()
	{
		event.preventDefault();
		let charge_line_item_attributes=[];
		if (this.validateChargesForm(this.state.addNotesList))
    {
  		//constructing the json here
  		this.state.charge_line_items.filter(item=> item.updated).map((item, index)=>
  		{
  			charge_line_item_attributes.push( item.charge_line_item)
  		});
  		this.update_charges({...charge_line_item_attributes});
    }
    else{
      this.setState({showErrors: true});
      this.focus();
    }
		
	}
	
	onRequestMount(resp, requestHadError)
	{
		if(!requestHadError)
		{
			let bill = resp.supplementary_service_order_bill_request.response.supplementary_service_order_bill;
			let items = resp.supplementary_service_order_bill_request.response.supplementary_service_order_bill.charge_line_items;
			let invoice_status = bill.invoice? bill.invoice.status : '';
			let invoice_id = bill.invoice? bill.invoice.id :'';
			let contract_name = bill.contract_name? bill.contract_name + "(" + bill.contract_id + ")" : '';
      this.setState({editable: resp.supplementary_service_order_bill_request.response.supplementary_service_order_bill["edit_charge?"] && this.props.canManipulateCharges});
      this.setState({recomputable: resp.supplementary_service_order_bill_request.response.supplementary_service_order_bill["recompute_charges?"] && this.props.canManipulateCharges});
      this.setState({automatic_charge_computation_required: resp.supplementary_service_order_bill_request.response.supplementary_service_order_bill["automatic_charge_computation_required?"]});
			this.setState({invoice_status: invoice_status, invoice_id: invoice_id, payment_mode:  bill.payment_mode});
			this.setState({percentage_unit_types: resp.percentage_unit_types_request.response.percentage_unit_types})
			this.setState({foc_reason_codes_list: this.getReasonsList(resp.foc_reason_code_request.response.foc_reason_codes)})
			this.setState({charge_line_items: this.buildChargeLineItemsForState(items), showMore: items.length > 2 ? false :true,
							addNotesList: this.setAddNotesArray(items) ,bill: bill, bill_id: bill.id, bill_number: bill.number, contract_name: contract_name});
			
		}
	}
	calculateSumTotalCharges(items)
	{
		var sumTotal =0.0;
		items.map((item) =>
			{ 
				sumTotal += isNaN(parseFloat(item.charge_line_item.total_charge))? 0.0 : parseFloat(item.charge_line_item.total_charge);
			}
			);
		return sumTotal;
	}

	setShowMore()
	{
		event.preventDefault();
		let show = this.state.showMore;
		this.setState({showMore: !show});
	}

	takeToInvoicePage(invoice_id, type, link_to_credit_or_debit_note)
	{
		if(link_to_credit_or_debit_note)
			window.location.href = "/invoices/".concat(invoice_id).concat("?").concat(link_to_credit_or_debit_note);
		else
			window.location.href = "/invoices/".concat(invoice_id).concat("?type=").concat(type);
	}

	onAlertDismiss(view){
		  event.preventDefault();
    	this.setState({showConfirmationDialog: false, view: view});
  }
  
  getReasonsList(items){
  	var reasonsList=[];
    if (items && items.length > 0)
  	{
      reasonsList.push({value:'', label: 'Select Reason'});
      items.map((reason, index) => 
        reasonsList.push({
          value: reason, 
          label: reason,
          
        })        
      );
  }
    return reasonsList;
  }
  successfulRevisionOfCharges(msg)
  {
    this.setState({showConfirmationDialog: false, view: 'view'});
    this.props.successfulUpdateOfCharges(msg);

  }
  unSuccessfulRevisionOfCharges(msg)
  {
    this.setState({showConfirmationDialog: false, view: 'view'});
    this.props.unsuccessfulUpdateOfCharges(msg);
  }

	render()
	{
  		var Card = ReactBootstrap.Card;
  		var Row = ReactBootstrap.Row;
  		var Col = ReactBootstrap.Col;
  		var Button = ReactBootstrap.Button;
  		var FormControl = ReactBootstrap.FormControl;
  		
  		const {bill_for} = this.state;
  		const {bill_number} = this.state;
  		const {showMore} = this.state;
  		const {invoice_status} = this.state;
  		const {invoice_id} = this.state;
  		const {payment_mode} = this.state;
  		const {link_to_invoice_type} = this.state;
  		const {link_to_credit_or_debit_note} = this.state;
  		
  		var sumTotal = this.calculateSumTotalCharges(this.state.charge_line_items);
  	  
  		var edit_priveleges = this.state.bill_for === "Vendor" ? ["edit_procurement_service_order_charges"] : ["edit_service_order_charges"];
  		var revision_privileges = this.state.bill_for === "Vendor"? ["can_revise_vendor_charges"] :["can_revise_customer_charges"];
      var provision_privileges = ["view_provision_dashboard"]
      var showEdit = this.state.editable && (this.props.service_order_status == "Canceled" ? false: true) && payment_mode!=="foc" && this.state.charge_line_items.length > 0 ;
      var showRecompute = this.state.recomputable && (this.props.service_order_status == "Canceled"? false: true) && payment_mode!=="foc" && !this.props.service_is_credit_or_debit_note;
      var showFOC = this.state.editable && (this.props.service_order_status === "Canceled" || this.props.service_order_status === "Completed" ? false: true) && (payment_mode === "foc"? this.state.charge_line_items.length >= 0 : this.state.charge_line_items.length >0);
      var showRevision = this.state.editable && this.state.recomputable && this.state.automatic_charge_computation_required && payment_mode!=="foc" && this.props.service_order_status =="Completed" && this.state.charge_line_items.length > 0;
      var taskButtonList=[{key:'edit_charges', action:bill_for? "edit_charges_for_".concat(bill_for.toLowerCase()) : "edit_charges", title:this.state.view === 'view'? "Edit Charges":"Exit Edit", className: this.state.view==='edit'? "fa fa-undo": "fa fa-rupee-sign" , show:showEdit, privileges:edit_priveleges},
                          {key:'provision', action:'provision_details', title: 'Provision', image: true, src: '/assets/record_pickup.png', show:true, privileges:provision_privileges},
                          {key:'recompute_charges', action: 'recompute_charges', title: 'Recompute Charges', className: this.state.isRecomputingCharges ? "fa fa-spinner" : "fa fa-calculator", show: showRecompute , privileges: edit_priveleges},
                          {key:'mark_foc', action: payment_mode !== "foc"? 'mark_foc':'reverse_foc', title: payment_mode!=="foc"? 'Mark FOC' : 'Reverse FOC', className: "fa fa-bookmark", show: showFOC  , privileges: edit_priveleges},
                          {key:'revise_charges', action: 'revise_charges', title: 'Revise Charges', className: "fa fa-file-medical-alt tipsy_tag", show: showRevision  , privileges: revision_privileges}]
        
      var top2Rows = !showMore ? this.state.charge_line_items.slice(0,2) : this.state.charge_line_items;	
      let errorList = [];
      var Spinner = ReactBootstrap.Spinner;
      if(this.state.showErrors)
      {
        this.state.addNotesList.map((item,index)  => ( 
         (item.error!=='')?errorList.push({error:item.error}) : null ));
      }
      
      return (
  			<React.Fragment>
  				{
          		this.state.showConfirmationDialog && this.state.view === "delete"  ? (<SXModal okButtonTitle={"OK"} showAlert={this.state.showConfirmationDialog} title="Alert" showOKButton={true} handleDismiss={(e)=> this.onAlertDismiss("edit")} onOkClick={(e)=> this.deleteChargeLineItemFromServer(e)}>
          			<b>Are you sure you want to delete this charge?</b> </SXModal>):  (null)
        	}
        	{
        			this.state.showConfirmationDialog && this.state.view === "recompute"  ? (<SXModal okButtonTitle={"OK"} showAlert={this.state.showConfirmationDialog} title="Alert" showOKButton={true} handleDismiss={(e)=> this.onAlertDismiss("view")} onOkClick={(e)=> this.recomputeCharges(e)}>
          			<b>Are you sure you want to recompute charges?</b> </SXModal>):  (null)
        	}
        	{
        			this.state.showConfirmationDialog && this.state.view === "mark_foc"  ? (<SXFOCDialogForm
        																																								 title = "Mark bill as FOC?"
        																																								 reasonsList={this.state.foc_reason_codes_list}
        																																								 showModalDialog= {this.state.showConfirmationDialog}
        																																								 handleDismiss={(e)=>this.onAlertDismiss("view")}
        																																								 handleSubmit={(e)=>this.mark_foc(e)}
        																																								 onChangeOfInput={(e)=>this.onChangeOfFocReasonCode(e)}/>):  (null)
        	}
        	{
        			this.state.showConfirmationDialog && this.state.view === "reverse_foc"  ? (<SXModal okButtonTitle={"OK"} showAlert={this.state.showConfirmationDialog} title="Alert" showOKButton={true} handleDismiss={(e)=> this.onAlertDismiss("view")} onOkClick={(e)=> this.reverse_foc(e)}>
          			<b>Are you sure you want to reverse FOC on this bill?</b> </SXModal>):  (null)
        	}
          {
              this.state.showConfirmationDialog && this.state.view === "revise_charges"?(<RevisionChargeForm percentage_unit_types= {this.state.percentage_unit_types} edit_priveleges={revision_privileges} chargeableType={"TransportOrder"} revisionFor={"Service Order"} chargeable_id={this.state.bill_id} service_order_id= {this.props.service_order_id} modalTitle={"Revise Charges for "+this.state.bill_for+" Bill"} handleDismiss={(e)=> this.onAlertDismiss("view")} successfulRevisionOfCharges={(msg)=> this.successfulRevisionOfCharges(msg)} unSuccessfulRevisionOfCharges={(msg)=>this.unSuccessfulRevisionOfCharges(msg)} />) :(null)
          }
          <FetchAndRender requests= {this.state.requests} onMount={(resp, requestHadError)=>this.onRequestMount(resp, requestHadError)}>
              {({responses, requestHadError}) => (
                <React.Fragment>
                {requestHadError ? (
                  <div> 
                  {
                  		Object.keys(responses).map(k => (
                  		responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error)}</div>) : null
                 		))
                  } 
                  </div>
                ) : (
                  
            <Card>
      				<Card.Header>
      				<Row >
      					<Col sm="8">
        					<b>{bill_for} Bill : &nbsp; {bill_number}</b><span> &nbsp; &nbsp; <a href="#" title="Invoice" onClick={()=>this.takeToInvoicePage(invoice_id,link_to_invoice_type.toLowerCase(), link_to_credit_or_debit_note)}>{invoice_id!==''?("("+invoice_id+")"): ''}</a></span>
        				</Col>
        				
        				<Col sm={{ span: 3, offset: 1}}>
        					<AddTaskButtons 
        					taskButtonList={taskButtonList} 
        					onActionButtonClick={(action)=>this.onActionButtonClick(action)}/>
       					</Col>
        			</Row>
        		</Card.Header>
        		<React.Fragment>
        		{ payment_mode === "foc"? (
              <Card.Body>
                <Card.Text><b>Bill has been marked FOC</b></Card.Text>
                <Card.Text><span><b>Total</b>&nbsp;&nbsp;</span><SXCurrency />{sumTotal.toFixed(2)}</Card.Text>
              </Card.Body>): 
        	 (
	      			<Card.Body ref={this.myRef}>

	      				<Card.Text>
	        				<b>Contract:</b>&nbsp;{this.state.contract_name!==''? this.state.contract_name:"N/A"}
	        			</Card.Text>
                {
                  this.state.showErrors && errorList.length > 0 ? (<SOChargesFormErrorContainer  
                  errors={errorList}/>):null
                }
	      			
	      				<SXFormHorizontal horizontalValue="false" hideSubmitButton={true} >
                {
                  this.state.isFetching? <Spinner animation="grow" />: null
                }
	        				<SXTable borderless responsive="sm" >
	         					<thead>
	            				<tr>
	              					<th sm="2">Charge Type</th>
	              					<th sm="1">Actual Units</th>
                          <th sm="1">Unit Charge (<SXCurrency />)</th>
	              					<th sm="1">Unit Measure</th>
                          <th sm="1">Fixed Charges (<SXCurrency />)</th>
                          <th sm="3">Total (<SXCurrency />)</th>
	              					<th sm="2"></th>
	            				</tr>
	          				</thead>
	          				<tbody>
	            				{top2Rows.map((charge_line_item, index) =>
	            				<React.Fragment key={index}> 
	            				
	            				<tr key={charge_line_item.key}>
	            					<React.Fragment>
	              					<td>
	              						<span>{charge_line_item.charge_line_item.is_penalty ? (<font color="red">{titleize(charge_line_item.charge_line_item.display_description, false)}</font>)
	              						: (titleize(charge_line_item.charge_line_item.display_description, false))} 
	              						<br/>
	              							{charge_line_item.charge_line_item.notes? "(Notes:"+charge_line_item.charge_line_item.notes+")":""}
	              						</span>
	              					</td>
	              				</React.Fragment>
	                      {charge_line_item.charge_line_item.is_tax_line == false ? (
	                      <React.Fragment>
	             					<td>
	             					{this.state.view == 'edit' && this.state.addNotesList[index].editUnitsField? 
	             						(<SXFieldGroup  
	                          				id={charge_line_item.key+"units"}
	                          				name="units" 
	                          				value = {charge_line_item.charge_line_item.units}
	                          				type="text" 
                                    pattern="d+"
	                          				onChange = {(e) =>this.onChangeOfInput(e, index)} />)
	                           			: (charge_line_item.charge_line_item.units)
	                      }
	                      </td>
	               				<td>
	              				{this.state.view === 'edit'  && this.state.addNotesList[index].editUnitChargeField?	(<input  
	                          					className={this.state.addNotesList[index].error.length > 0 ? "so_highlight_error" : ""}
                                      id={charge_line_item.key+"unit_charge"} 
                                      name="unit_charge" 
                                      value = {charge_line_item.charge_line_item.unit_charge }
                                      onChange = {(e) =>this.onChangeOfInput(e, index)}
                                      type ="text"
                                      size ='12' 
                                      title={this.state.addNotesList[index].error.length > 0? this.state.addNotesList[index].error : "Unit charge"}/> )
	              							: (isNaN(parseFloat(charge_line_item.charge_line_item.unit_charge))? 0.0.toFixed(2) : parseFloat(charge_line_item.charge_line_item.unit_charge).toFixed(2))
                 				}
	              				</td>
	              				<td>{charge_line_item.charge_line_item.unit_measure != "Absolute" ? charge_line_item.charge_line_item.unit_measure : null }</td>
	              				<td>{charge_line_item.charge_line_item.fixed_charge ? parseFloat(charge_line_item.charge_line_item.fixed_charge).toFixed(2) : 0.0.toFixed(2) }</td>
	                      </React.Fragment>
	                        ) : (<React.Fragment> <td /><td /><td /><td />  </React.Fragment> ) } 
	                      <td>{this.state.addNotesList[index].minimumChargeApplicable ?  (<span>{parseFloat(charge_line_item.charge_line_item.total_charge).toFixed(2)} <i className="fa fa-star-of-life tipsy_tag" alt="minimum" title="Minimum Charge" style={{"color": "blue"}}></i></span>) : this.state.addNotesList[index].maximumChargeApplicable ? (<span>{parseFloat(charge_line_item.charge_line_item.total_charge).toFixed(2)} <i className="fa fa-star-of-life tipsy_tag" alt="maxmimum" title="Maximum Charge" style={{"color": "blue"}}></i></span>) : parseFloat(charge_line_item.charge_line_item.total_charge).toFixed(2)}</td>
	              				<td>{this.state.view === 'edit'? <AddActionButtonsForCharges
	              													 rowNum = {index}	
	              													 edit_priveleges={edit_priveleges}
	              													 originalChargeItem={this.state.addNotesList[index].originalChargeItem}
	                                         isTaxLine = { charge_line_item.charge_line_item.is_tax_line }
	                                         isPenaltyLine = {charge_line_item.charge_line_item.is_penalty}
	                                         service_is_credit_or_debit_note = {this.props.service_is_credit_or_debit_note}
	              													 showEditNotesButton={charge_line_item.charge_line_item.notes ? true:false}
	              													 addNotes={this.state.addNotesList[index].addNote}
	              													 charge_name={titleize(charge_line_item.charge_line_item.display_description)}
	              													 onActionButtonClick={(action, index)=>this.onActionButtonClickInRow(action, index)}/>:null}
	              				</td>
	            				</tr>
	            				{this.state.view === "edit" && this.state.addNotesList[index].addNote ? (<tr key={charge_line_item.id+"notes_field"}>
	            						<td> <span>Notes:<SXFieldGroup 
	              							id={charge_line_item.key+"notes"} 
	                        		name="notes" 
	                        		defaultValue={charge_line_item.charge_line_item.notes? charge_line_item.charge_line_item.notes:""} 
	                        		type="text" 
	                        		onChange = {(e) =>this.onChangeOfNotes(e, index)} /></span>
	                        </td>
	            						<td>&nbsp;</td>
	            						<td>&nbsp;</td>
	            						<td>&nbsp;</td>
	            						<td>&nbsp;</td>
	            						<td>&nbsp;</td>
	            						<td>&nbsp;</td>
	            					</tr>): null }
	            				</React.Fragment>)
											}
	            				{this.state.charge_line_items.length > 2 ? (<tr key="more_button" >
	              					<td> &nbsp; </td>
	            						<td> &nbsp; </td>
	            						<td> &nbsp; </td>
	            						<td> &nbsp; </td>
	            						<td> &nbsp; </td>
	                				<td ><Button variant="link" onClick={()=> this.setShowMore()} >{!showMore? "more...": "hide..."} </Button>
	                				</td>
	                				<td> &nbsp; </td>
	              					</tr>) :(null)
	              			}	            				
	            				<tr key="sum_total">
	            					<td><b>Total</b></td>
	            					<td> &nbsp; </td>
	            					<td> &nbsp; </td>
	            					<td> &nbsp; </td>
	            					<td> &nbsp; </td>
	            					<td> &nbsp; </td>
                        <td><SXCurrency />{sumTotal.toFixed(2)}</td>
	            				</tr>
	            				<tr key="submit">
	            				  <td> &nbsp; </td>
	            					<td> &nbsp; </td>
	            					<td> &nbsp; </td>
	            					<td> &nbsp; </td>
	            					<td> &nbsp; </td>
                        <td> &nbsp; </td>
	            					<td>{this.state.view === "edit" && !this.state.isFetching? (<span className="button"> <button variant="primary" onClick={(e)=>this.onFormSubmit()}>
	            														Submit
	          						</button></span>): null}  </td>
	            				</tr>
	          				</tbody>
	        				</SXTable>
	        			</SXFormHorizontal>
	   			    </Card.Body>
	   			  )
						}
   			    </React.Fragment>
    				</Card>
          )}
          </React.Fragment>
          )}
         </FetchAndRender>
  		  </React.Fragment>
    		
    		
  		);
  	}
}

const AddActionButtonsForCharges = (props) =>{
	var Button = ReactBootstrap.Button;
	var Row = ReactBootstrap.Row;
	var Col = ReactBootstrap.Col;
	const rowNum = props.rowNum;
	const addNotes = !props.addNotes;
	const originalChargeItem = props.originalChargeItem;
  const isTaxLine = props.isTaxLine;
  const isPenaltyLine = props.isPenaltyLine;
  const isCreditDebitNoteService = props.service_is_credit_or_debit_note;
	
	const addNotesClassName = props.showEditNotesButton? "fa fa-pencil-alt" : "fa fa-list-alt";
	const hideNotesClassName = "fa fa-list-alt";
	
	var actionButtonList=[{key:'add_notes', action: "toggle_add_hide_notes", title: addNotes? (props.showEditNotesButton? "Edit notes": "Add Notes") : "Hide Notes", className:  addNotes ? addNotesClassName : hideNotesClassName, show:true , privileges:props.edit_priveleges},
                      {key: 'add', action: "add_charge_line_item", title: "Add New ".concat(props.charge_name), className:"fa fa-plus-circle", show: isCreditDebitNoteService ? (originalChargeItem && !isTaxLine && !isPenaltyLine) : (originalChargeItem && !isTaxLine ? true : false), privileges:props.edit_priveleges},
                      {key:'delete', action: "delete_line_item", title: "Delete ".concat(props.charge_name), className:"fa fa-minus-circle", show: originalChargeItem ? false : true, privileges:props.edit_priveleges},
                                    
                      ];
    
  	return(
    <div className="no-pad actionButtons">
    <Row>
    
    {
      actionButtonList.map((button, index)=>(button.show == true? (
        button.privileges ? ( <IfAuthorized key={"privilege_for_"+button.key} privileges={button.privileges} displayForNotAuthorized={DisplayForNotAuthorizedNull} >
        <div key={button.key} className="no-pad"> <Col  sm="1">
        <i className={button.className} title={button.title} aria-hidden="true" onClick={(id)=>props.onActionButtonClick( button.action, props.rowNum)} />
        </Col></div></IfAuthorized>): 
        (<div key={button.key} className="no-pad"> <Col sm="1">
        <i  className={button.className} title={button.title} aria-hidden="true" onClick={(id)=>props.onActionButtonClick( button.action, props.rowNum)} />
        </Col></div>)):null))
    }
   
    </Row></div>
    );
}
const SXFOCDialogForm = (props) =>{
  const modalTitle = props.title;
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
    
  return(

    <SXModal message={props.message} showAlert={props.showModalDialog} title={modalTitle} handleDismiss={(e)=> props.handleDismiss(e)} showOKButton={true} onOkClick={(e)=> props.handleSubmit(e)}>
    <SXFormHorizontal  hideSubmitButton={true} horizontalValue = "true" >
    	{ props.reasonsList.length> 1 ?(
        <Row>
         <Col>
            <SXSelectGroup  className="custom_select" id="focReason" label = "Reason For Marking As FOC: " name="foc_reason_code" type="select" items={props.reasonsList} onChange ={(e)=> props.onChangeOfInput(e)} />
          </Col>
        </Row>): null
      }
    </SXFormHorizontal>
    </SXModal>
    );


}

function addAfter(array, index, newItem) {
    return [
        ...array.slice(0, index),
        newItem,
        ...array.slice(index)
    ];
}
const SOChargesFormErrorContainer =(props)=>{
   var Card = ReactBootstrap.Card;
   return (
    <Card  style={{ backgroundColor: '#FFF9D8',  margin: '10px', width: 'auto' }}>
    <Card.Body>
      <Card.Title style={{font: '20px'}}>The following errors prevented the form from being submitted</Card.Title>
      <ol type="1">
      <Card.Text className="so_error_list">
      
        {(props.errors).map((error,index)  => ( 
         (error.error!='')? (
          <li 
          key={index}
          id={error}
                   >
          {error.error}
        </li>):null))
      }
        </Card.Text>
        </ol>
        </Card.Body>
      </Card>
      );
  
}
