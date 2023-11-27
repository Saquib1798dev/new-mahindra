class AdditionalChargeForm extends React.Component{
	constructor(props)
	{
		super(props);
    
		this.state = {
			requests: {
				percentage_unit_types_request:{url:"/uiapi/supplementary_service_orders/get_percentage_unit_types/"},
				additional_charges_request: {url:"/uiapi/charges/get_additional_charge_types?chargeable_type=TransportOrder&chargeable_id=".concat(this.props.chargeable_id), id:"get_additional_charge_types_for_vendor_bill"},		
				recoverable_customer_list_request: {url:"/uiapi/supplementary_service_orders/".concat(this.props.service_order_id).concat("/get_recoverable_list")}
			},
			view: 'view',
			valid_uom_for_charge_type_requests: {},
			valid_uoms_for_charge_type_request_url: "/uiapi/charges/get_valid_uoms_for_charge_type?chargeable_type=TransportOrder&chargeable_id=".concat(this.props.chargeable_id).concat("&charge_type="),
			showErrors: false,
			showModalDialog: true,
			bill: '',
			errors:
			{
				unit_charge: []
			},
			bill_id:'',
			current_row: 0,
			bill_number:'',
			charge_line_items:[],
			errorList: [],
			showMore: false,
			percentage_unit_types:[],
			recovered_from_customer: false,
      isFetching: false,
      showToast: false,
      recoverable_customer_list: [],
      recoverable_from_customer_options_list: [{label:"Yes", checked:false, disabled: false},{label: "No", checked:true, disabled:false}]
		}
		
		
    this.myRef = React.createRef(); 
    this.focus = this.focus.bind(this);
    
		
	}

  focus(){
    
    window.scrollTo(0, this.myRef.current.offsetTop);
  }
  showToastMessage(message)
  {
    
    this.setState({showToast: true, toastMessage:message});
  }
  onCloseToast(e)
  {
    
    this.setState({showToast: false, toastMessage:''});
    //ReactDOM.render(<SupplementaryServiceOrderShow onBackButtonPressed={(e)=>this.onBackButtonPressed(e)} id={this.props.id}/>, document.getElementById('root') );
    //window.location = "/service_orders/".concat(this.props.id);
  }

  handleRecoverableFromCustomerChange(e, index)
  {
  	
    let name= e.target.name;
    let value = e.target.checked;
    // 1. Make a shallow copy of the items
    let items = [...this.state.recoverable_from_customer_options_list];
    
    // 2. Make a shallow copy of the item you want to mutate
    items.map((item, count) =>{
    	item["checked"] = count == index ? value : !value; 
    })

    this.setState(prevState => ({
                  ...prevState,
                  [name]: items[0]["checked"],
                  recoverable_from_customer_options_list: items
                
    }));
  }
  	
	buildAdditionalChargesList(items)
	{
	
		let additionalChargesArray = [];
		items.map((item, index) =>
			{
				
				additionalChargesArray.push({label: humanize(item), value: item})

		});
		return additionalChargesArray;
	}
	buildChargeLineItemsForState(items)
	{
		let chargeLineItemsArray = [];
		let errorList = [];
		
		if (items.length == 1)
		{
			chargeLineItemsArray.push({charge_line_item: {description: items[0], units: 1, unit_charge: 0.0, unit_measure: "Absolute", total_charge:0.0}, key:`${items}_${0}`, updated: false, valid_uom_list: []})
		}
		else{
			items.map((item,index)=>{
				chargeLineItemsArray.push({charge_line_item: {description: item, units: 1, unit_charge: 0.0, unit_measure: "Absolute", total_charge:0.0}, key:`${item}_${index}`, updated: false, valid_uom_list: []})
			});
		}
		chargeLineItemsArray.forEach((item, index)=> 
			{
				errorList.push({
          unit_charge_error: isNaN(parseFloat(item.charge_line_item.unit_charge)) || parseFloat (item.charge_line_item.unit_charge) <= 0.0 ? 'Unit Charge has to be greater than 0' : '',
          units_error: (isNaN(parseInt(item.charge_line_item.units))|| parseInt(item.charge_line_item.units) < 0) ? 'Units has to be greater than 0' : ''})
			});
		this.setState({errorList: errorList});
		return chargeLineItemsArray;
	}
	buildRecoverableListAndSetState(items)
	{
		let recoverable_list = [];
				
		if(items && items.length > 0)
		{
			items.map(item=>{
				recoverable_list.push({label: item, value: item})
			});
			this.setState({recoverable_customer_list: recoverable_list});
			this.setState({recoverable_number: recoverable_list[0].value});
		}
		else{
			this.setState({recoverable_customer_list: recoverable_list});
			this.setState({recoverable_number: null});
			//have to disable recoverable from customer also
    	let options = [...this.state.recoverable_from_customer_options_list];
    
    	options.map((option, count) =>{
    		option["disabled"] = true; 
    		option["checked"] = option.label === "Yes" ? false : true;
    	})

    	this.setState(prevState => ({
                  ...prevState,
                  recoverable_from_customer_options_list: options,
                  recovered_from_customer: false
                
    }));

		}
		
	}
	
 	onActionButtonClickInRow(action, index)
	{
		switch(action)
		{
			case 'add_charge_line_item': this.addNewChargeLineItem(index);
			break;
			case 'delete_line_item': this.deleteChargeLineItem(index);
			break;
			default:break;
		}
	}
	
	
	handleChangeOfAdditionalChargeType(e, index)
	{
		let name= e.target.name;
    let value = e.target.value;
    // 1. Make a shallow copy of the items
    let items = [...this.state.charge_line_items];
    let flagList = [...this.state.errorList];
    // 2. Make a shallow copy of the item you want to mutate
    let item = {...items[index]};
    let flagItem = {...flagList[index]}
    item.charge_line_item["description"] = value;
    
    //flagItem["error"] = isNumeric(item.charge_line_item.unit_charge) && parseFloat(item.charge_line_item.unit_charge) > 0.0 ? '' : "Unit charge has to be greater than 0";
    if(item.charge_line_item["unit_measure"] == "Absolute")
    {
    	item.charge_line_item["units"] = 1;
    }
    flagItem["unit_charge_error"] = !isNumeric(item.charge_line_item.unit_charge) && parseFloat(item.charge_line_item.unit_charge) < 0.0 ? "Unit charge has to be greater than 0" : "";
    flagItem["units_error"] = !isNumeric(item.charge_line_item.units) || parseFloat(item.charge_line_item.units) < 0.0 ? "Units has to be greater than 0" : '';
    let isUnitMeasurePercentVal= this.state.percentage_unit_types.includes(item.charge_line_item["unit_measure"])
    let total_charge = isUnitMeasurePercentVal ? (parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])/100 ) :
    						(parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])) ;
    					
    item.charge_line_item["total_charge"] = isNaN(total_charge) ? 0.0 : (total_charge) ;
    // 4. Put it back into our array. N.B. we *are* mutating the array here, but that's why we made a copy first
    item["updated"] = true;
    items[index] = item;
    // 5. Set the state to our new copy
    this.setState({current_row: index});
    this.setState({charge_line_items:items, errorList:flagList, showErrors: false});
    this.setState({valid_uom_for_charge_type_requests:{valid_uoms_for_charge_type_request:{url: this.state.valid_uoms_for_charge_type_request_url.concat(value)} } });
	}

	handleChangeOfUOM(e, index)
	{
		let name= e.target.name;
    let value = e.target.value;
    // 1. Make a shallow copy of the items
    let items = [...this.state.charge_line_items];
    let flagList = [...this.state.errorList];
    // 2. Make a shallow copy of the item you want to mutate
    let item = {...items[index]};
    let flagItem = {...flagList[index]}
    item.charge_line_item["unit_measure"] = value;
    
        
    if(item.charge_line_item["unit_measure"] == "Absolute")
    {
    	item.charge_line_item["units"] = 1;
    }
    flagItem["unit_charge_error"] = !isNumeric(item.charge_line_item.unit_charge) && parseFloat(item.charge_line_item.unit_charge) < 0.0 ? "Unit charge has to be greater than 0" : "";
    flagItem["units_error"] = !isNumeric(item.charge_line_item.units) || parseFloat(item.charge_line_item.units) < 0.0 ? "Units has to be greater than 0" : '';
    
    let isUnitMeasurePercentVal= this.state.percentage_unit_types.includes(item.charge_line_item["unit_measure"])
    
    let total_charge = isUnitMeasurePercentVal ? (parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])/100 ) :
    						(parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])) ;
    					
    item.charge_line_item["total_charge"] = isNaN(total_charge) ? 0.0 : (total_charge) ;
    // 4. Put it back into our array. N.B. we *are* mutating the array here, but that's why we made a copy first
    item["updated"] = true;
    items[index] = item;
    // 5. Set the state to our new copy
    this.setState({current_row: index});
    this.setState({charge_line_items:items, errorList:flagList, showErrors: false});
	}
	
	onChangeOfInput(e,index)
	{
		
			let name= e.target.name;
    	let value = e.target.value;
    	
    	// 1. Make a shallow copy of the items
    	let items = [...this.state.charge_line_items];
    	let flagList = [...this.state.errorList];
    	// 2. Make a shallow copy of the item you want to mutate
    	let item = {...items[index]};
    	let flagItem = {...flagList[index]}
    	// 3. Replace the property you're intested in
      item.charge_line_item[name] = isNaN(value) ? 0.0 : value;
      
      flagItem["unit_charge_error"] = !isNumeric(item.charge_line_item.unit_charge) && parseFloat(item.charge_line_item.unit_charge) < 0.0 ? "Unit charge has to be greater than 0" : "";
    	flagItem["units_error"] = !isNumeric(item.charge_line_item.units) || parseFloat(item.charge_line_item.units) < 0.0 ? "Units has to be greater than 0" : '';
          
    	//check if the unit_measure is a %  type, the do the math accordingly
    	let isUnitMeasurePercentVal= this.state.percentage_unit_types.includes(item.charge_line_item["unit_measure"])
    	
    	  	
    	let total_charge = isUnitMeasurePercentVal ? (parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])/100 ) :
    						(parseFloat(item.charge_line_item["units"])*parseFloat(item.charge_line_item["unit_charge"])) ;
    				
    	item.charge_line_item["total_charge"] = isNaN(total_charge) ? 0.0 : (total_charge) ;
    	// 4. Put it back into our array. N.B. we *are* mutating the array here, but that's why we made a copy first
    	item["updated"] = true;
      items[index] = item;
    	flagList[index] = flagItem;
    	// 5. Set the state to our new copy
    	this.setState({charge_line_items:items, errorList:flagList, showErrors: false, current_row: index});
	}
	handleRecoverableNumberChange(e)
	{
		let name = e.target.name;
		let value = e.target.value;
		
		this.setState(prevState => ({ 
       					...prevState,
                [name]: value,
                showErrors: false
    }));
	}
  	
	addNewAdditionalChargeLine(index)
	{
		const items = this.state.charge_line_items;
		var newItems = items.slice(0);
		const notesList = this.state.errorList;
		var newNotesList = notesList.slice(0);
		
		let item_copied = JSON.parse(JSON.stringify(newItems[index])); //deep cloning the object
		
		item_copied.charge_line_item.units = 1.0;
		item_copied.charge_line_item.id = null;
		
    item_copied.charge_line_item.unit_charge = 0.0;
    
    item_copied.charge_line_item.unit_measure ="Absolute";
		item_copied.key = Date.now(); //have to create a unique id
    item_copied.updated = true;
    
		let isUnitMeasurePercentVal= this.state.percentage_unit_types.includes(item_copied.charge_line_item.unit_measure)
		
		
		let temp_total = isUnitMeasurePercentVal ? (parseFloat(item_copied.charge_line_item.units) * parseFloat(item_copied.charge_line_item.unit_charge) /100 ) : (parseFloat(item_copied.charge_line_item.units) * parseFloat(item_copied.charge_line_item.unit_charge) );
		
		let total_charge = isNaN(temp_total) ? 0.0 : temp_total;
		
		item_copied.charge_line_item.total_charge = item_copied.charge_line_item.is_penalty ? total_charge * -1 : total_charge * 1;
		
		//adding the item after a specific index
		newItems = addAdditionalChargeAfter(items,index+1,item_copied);
		
		var newAddNoteListItem = {unit_charge_error: 'Unit Charge has to be greater than 0', units_error: '' } ;
		
		//adding the addnoteslist after the given item
		newNotesList = addAdditionalChargeAfter(notesList,index+1, newAddNoteListItem);
		this.setState({charge_line_items: newItems, errorList: newNotesList, showErrors:false});
	}

	deleteChargeLineItem(index)
	{
		
		this.setState({
    			charge_line_items: this.state.charge_line_items.filter((_, i) => i !== index),
    			errorList: this.state.errorList.filter((_, i)=> i!== index),
          showErrors:false
  	});
		
		
	}
	update_charges(charge_line_item_attributes)
	{
		let chargeable_id = this.props.chargeable_id;
		let so_id = this.props.service_order_id;
		let charge_line_item_attributes_json = {charge_line_items_attributes: charge_line_item_attributes}
 		let add_new_charges_request = {url:"/uiapi/charges/add_new_charge?chargeable_type=TransportOrder&chargeable_id=".concat(chargeable_id), method: "POST", body: null, id: "add_new_charge_line"}
  	request = add_new_charges_request;
  	request.body = {transport_order: charge_line_item_attributes_json, recovered_from_customer: this.state.recovered_from_customer, recoverable_number: this.state.recoverable_number}
  	fetchData = new FetchData(request);
  	this.setState({isFetching:true, isRecomputingCharges: true})
		fetchData.execute()
 		 .then(response => {
    		return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
   		})
   		.then(response => {
  
     		if(response.ok) {
                           
      			let bill = response.body;
      			this.setState({isFetching:false, showErrors:false});
      			this.props.successfulAdditionOfCharges("Charges added successfully", bill);
      			
     		} else {
      			
      			let apiErrorMsg = response.body.exception instanceof Array ? convert_exception_array_to_string(Object.values(response.body.exception)) : response.body.exception.message; 
      			this.setState({isFetching:false, isRecomputingCharges: false, showErrors:false});
      			//this.props.unSuccessfulAdditionOfCharges(apiErrorMsg);
      			this.showToastMessage(apiErrorMsg);
      			

     		}
  		 })
   		.catch(error => {
    
    		console.log(error);
    		this.setState({isFetching:false, showErrors:false});
           
     });
       
	}

  
  validateChargesForm(notesList)
  {
    let valid = true;
    notesList.map(item=>{ (item.unit_charge_error.length > 0  || item.units_error.length > 0 ) && (valid = false)});
    return valid;
  }

	onFormSubmit()
	{
		event.preventDefault();
		let charge_line_item_attributes= [];
		if (this.validateChargesForm(this.state.errorList))
    {
  		//constructing the json here
  		this.state.charge_line_items.map((item, index)=>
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
			
			let items = resp.additional_charges_request.response.additional_charge_types;
			
			this.setState({percentage_unit_types: resp.percentage_unit_types_request.response.percentage_unit_types})
			
			this.setState({current_row: 0});
			this.setState({additional_charges: this.buildAdditionalChargesList(items), charge_line_items: this.buildChargeLineItemsForState([items[0]])});
			this.setState({valid_uom_for_charge_type_requests:{valid_uoms_for_charge_type_request:{url: this.state.valid_uoms_for_charge_type_request_url.concat(items[0])} } });
			this.buildRecoverableListAndSetState(resp.recoverable_customer_list_request.response.recoverable_list);
		}
	}
	validUOMRequestMount(resp, requestHadError)
	{
		if(!requestHadError)
		{
			
			let valid_uom_list = [];
			
			resp.valid_uoms_for_charge_type_request.response.data.map((uom,index)=>{
				valid_uom_list.push({label: uom[0], value: uom[1]});
			});
			let index = this.state.current_row;

			// 1. Make a shallow copy of the items
    	let items = [...this.state.charge_line_items];
    	
    	// 2. Make a shallow copy of the item you want to mutate
    	let item = {...items[index]};
    	
    	// 3. Replace the property you're intested in
      item.valid_uom_list = valid_uom_list
      
      
    	// 4. Put it back into our array. N.B. we *are* mutating the array here, but that's why we made a copy first
    	item["updated"] = true;
      items[index] = item;
    	
    	// 5. Set the state to our new copy
    	this.setState({charge_line_items:items, showErrors: false, current_row: index});
			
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


	onAlertDismiss(view){
		  event.preventDefault();
    	this.setState({showConfirmationDialog: false, view: view});
  }
  

  handleDismiss()
  {
    event.preventDefault();
    this.setState({showModalDialog:false});
    this.props.handleDismiss();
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
  		
  		var sumTotal = this.calculateSumTotalCharges(this.state.charge_line_items);	
      
      var Spinner = ReactBootstrap.Spinner;
           
      return (
      	<SXModal dialogClassName={"custom-modal-content"}  showAlert={this.state.showModalDialog} title={this.props.modalTitle} handleDismiss={(e)=> this.handleDismiss(e)} >
  			<React.Fragment>    
  			{this.state.showToast == true ?(<SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/>):null}    	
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
                ) : 
                (
                  
            			<Card>
      				
        						<React.Fragment>
        						{ 
	      							<Card.Body ref={this.myRef}>
                			{
                  			this.state.showErrors && this.state.errorList.length > 0 ? (<SOAdditionalChargesFormErrorContainer  
                 			  errors={this.state.errorList}/>):null
                			}
	      			
	      							<SXFormHorizontal horizontalValue="false" hideSubmitButton={true} >
                			{
                  			this.state.isFetching ? <Spinner animation="grow" />: null
                			}
	        						<SXTable borderless responsive="sm" >
	         							<thead>
	            						<tr>
		              					<th sm="2">Charge Type</th>
		              					<th sm="1">Actual Units</th>
	                          <th sm="1">Unit Charge (<SXCurrency />)</th>
		              					<th sm="3">Unit Measure</th>
	                          <th sm="2">Total Charge(<SXCurrency />)</th>
		              					<th sm="1"></th>
		              					<th sm="1"></th>
	            						</tr>
	          						</thead>
		          					<tbody>
			            				{this.state.charge_line_items.map((charge_line_item, index) =>
			            				<React.Fragment key={index}> 
			            					<tr key={charge_line_item.key}>			            					
			              					<td sm="2">
			              						<SXSelectGroup chosen={true}  
			              							disabled={false}             							             							
			              							id={`description_${index}`}
			              							defaultVal={charge_line_item.charge_line_item.description} 
			              							name="description" 
			              							type="select" 
			              							items={this.state.additional_charges} 
			              							onChange ={(e)=> this.handleChangeOfAdditionalChargeType(e, index)} />
			              					</td>                
			             						<td sm="1">
			             							<input  
			             								className={this.state.errorList[index].units_error.length > 0 ? "so_highlight_error" : ""}
			                        		disabled={charge_line_item.charge_line_item["unit_measure"] == "Absolute" ? true : false}
			                        		id={`units_${index}`}
			                        		name="units" 
			                        		value = {charge_line_item.charge_line_item.units}
			                          	type="text" 
			                          	size ='12' 
			                          	title = {"Units"}
		                              pattern="d+"
			                            onChange = {(e) =>this.onChangeOfInput(e, index)} />
			                        </td>
			               					<td sm="1">
			              						<input  
			                          	className={this.state.errorList[index].unit_charge_error.length > 0 ? "so_highlight_error" : ""}
		                              id={`unit_charge_${index}`} 
		                              name="unit_charge" 
		                              value = {charge_line_item.charge_line_item.unit_charge }
		                              onChange = {(e) =>this.onChangeOfInput(e, index)}
		                              type ="text"
		                              size ='12' 
		                              title={"Unit charge"} /> 	              							
		                  				</td>
			  	            				<td sm="3">
			  	            					{
		                    					Object.keys(this.state.valid_uom_for_charge_type_requests).length > 0 ? (
		                    						<FetchAndRender requests = {this.state.valid_uom_for_charge_type_requests} onMount = {(resp, hadError) => this.validUOMRequestMount(resp, hadError)} >
		                    							{({ responses, requestHadError}) => (
		                     								<React.Fragment>
		                     									{ requestHadError ? (
		                        								<div> 
		                        								{
		                  												Object.keys(responses).map(k => (
		                  													responses[k].error ? 
		                  													(<div key={k}>{JSON.stringify(responses[k].error)}</div>) 
		                  													: null
		                 													))
		                  											} 
		                  											</div>
		                        							) :
		                        							(
		                          							<SXSelectGroup 
		                            							disabled={false} 
		                            							chosen={true}
		                            							id={`unit_measure_${index}`} 
		                            							defaultVal={charge_line_item.charge_line_item.unit_measure}
		                            							name="unit_measure"
		                            							type="select" 
		                            							items={charge_line_item.valid_uom_list} 
		                            							onChange={(e)=> this.handleChangeOfUOM(e, index)} />                      
		                       								)
		                       								}
		                      								</React.Fragment>
		                       						)}
		                      					</FetchAndRender>
		                      				) : (null)
		                  					}				
			  	            				</td>
			              				               
			                      	<td sm="2">
			                      		{parseFloat(charge_line_item.charge_line_item.total_charge).toFixed(2)}
			                      	</td>

			              					<td sm="1">
			              					{
			              						(index > 0) ? (<AddActionButtonsForAdditionalCharges
			              							rowNum = {index}	
			              							charge_name={titleize(charge_line_item.charge_line_item.description)}
			              							onActionButtonClick={(action, index)=>this.onActionButtonClickInRow(action, index)}
			              						/>) :(null)	
			              					}
			              						
			              					</td>
			              					<td sm="1"></td>
			            					</tr>
			            		
			            				</React.Fragment>)}
			            				<tr key="add_item_button" >
			              				<td> &nbsp; </td>
			            					<td >
			            						<Button variant="link" 
			            							onClick={()=> this.addNewAdditionalChargeLine(this.state.charge_line_items.length - 1)} >
			            							{"+ Add Item "} 
			            						</Button>
			                			</td>
			                			<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			              			</tr>
			              				            				
			            				<tr key="sum_total">
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td><b>Total: </b></td>
		                        <td><SXCurrency />{sumTotal.toFixed(2)}</td>
			            				</tr>
			            				<tr key="recoverable_from_customer_radio">
			            				  
			            					<td>
			            						{
			            							<SXRadioButtonGroup
			            							name = {"recovered_from_customer"}
			            							mandatory = {false}
			            							label = {"To be recovered from customer"}
			            							items ={this.state.recoverable_from_customer_options_list}
			            							onChange={(e, index)=>this.handleRecoverableFromCustomerChange(e, index)}
			            							/>
			            						} 
			            					</td>
			          						<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
		                        <td> &nbsp; </td>
			            				</tr>
			            				{
			            					this.state.recovered_from_customer ? (
			            					<tr key="recoverable_from_customer_input">
			            				
			            						<td>
			            						{this.state.recoverable_customer_list && this.state.recoverable_customer_list.length > 1 ? 
			            							( <SXSelectGroup 
		                            		disabled={false} 
		                            		chosen={true}
		                            		id={`recoverable_number_select_field`} 
		                            		defaultVal={this.state.recoverable_number}
		                            		name="recoverable_number"
		                            		label={"Select Recoverable Number"} 
		                            		mandatory ={true}
		                            		type="select" 
		                            		items={this.state.recoverable_customer_list} 
		                            		onChange={(e)=> this.handleRecoverableNumberChange(e)} />)
			            							:
			            							(<SXFieldGroup
		              							id={"recoverable_number_text_field"} 
		                        		name="recoverable_number"
		                        		defaultValue={this.state.recoverable_number} 
		                        		label = {"Recoverable Number"}
		                        		type="text" 
		                        		onChange = {(e) =>this.handleRecoverableNumberChange(e)} />)
			            						}
			            						</td>
			          							<td> &nbsp; </td>
			            						<td> &nbsp; </td>
			            						<td> &nbsp; </td>
			            						<td> &nbsp; </td>
			            						<td> &nbsp; </td>
		                        	<td> &nbsp; </td>
		                        	</tr> ) :(null)

			            				}

			            				<tr key="submit">
			            				  <td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
		                        <td> &nbsp; </td>
			            					<td>{!this.state.isFetching ? (<span className="button"> <button variant="primary" onClick={(e)=>this.onFormSubmit()}>
			            														Submit
			          						</button></span>): null}  </td>
			            				</tr>
			          				</tbody>
	        				</SXTable>
	        			</SXFormHorizontal>
	   			    </Card.Body>
	   			  
						}
   			    </React.Fragment>
    				</Card>
          )}
          </React.Fragment>
          )}
         </FetchAndRender>
  		  </React.Fragment>
  		  </SXModal>
    		
    		
  		);
  	}
}

const AddActionButtonsForAdditionalCharges = (props) =>{
	var Button = ReactBootstrap.Button;
	var Row = ReactBootstrap.Row;
	var Col = ReactBootstrap.Col;
	const rowNum = props.rowNum;

	var actionButtonList	=	[
                      			{key:'delete', action: "delete_line_item", title: "Delete ".concat(props.charge_name), className:"fa fa-minus-circle", show: true, privileges: ["edit_procurement_service_order_charges"]},
                                 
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


function addAdditionalChargeAfter(array, index, newItem) {
    return [
        ...array.slice(0, index),
        newItem,
        ...array.slice(index)
    ];
}
const SOAdditionalChargesFormErrorContainer =(props)=>{
   var Card = ReactBootstrap.Card;
   
   return (
    <Card  style={{ backgroundColor: '#FFF9D8',  margin: '10px', width: 'auto' }}>
    <Card.Body>
      <Card.Title style={{font: '20px'}}>The following errors prevented the form from being submitted</Card.Title>
      <ol type="1">
      <Card.Text className="so_error_list">
      
        {
        	props.errors.map((error,index) => (
                  		Object.keys(error).map(k => error[k].length > 0  ?
        	(<li key={index} id={`${k}_${index}`}>{error[k]}</li>) : null)))
      	}
        </Card.Text>
        </ol>
        </Card.Body>
      </Card>
      );
  
}
