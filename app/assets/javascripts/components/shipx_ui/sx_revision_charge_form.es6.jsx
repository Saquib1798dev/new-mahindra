class RevisionChargeForm extends React.Component
{
	constructor(props)
	{
		super(props);
		this.state = {
      showModalDialog: true,
      showErrors: false,
      errors:{
        revision_check:'Please select atleast one charge to be revised'
      },
      percentage_unit_types: this.props.percentage_unit_types,
      select_all: false,
      charge_line_items: [], 
      field_ids:[],
      is_default:false, 
      requests:{revision_charges_request:{url:"/uiapi/revision_request_headers/view_charge_revision?type=Charge&type_id=2&chargeable_type=TransportOrder&chargeable_id=".concat(this.props.chargeable_id), id:"get_revision_charges_request"} },
      revision_check: []
    }

	}
	buildChargeLineItemsForState(items, revised_charges)
	{
		const data = items.filter(item=> item.charge_line_item.is_tax_line == false)
		//const data = [].concat(filtered_items);
		let chargeLineItemsArray = [];
		//There should be a more efficient way to find the revised charfge line item, this looks very expensive
		data.map(item=>
			{
				chargeLineItemsArray.push(
					{
						charge_line_item: item.charge_line_item, 
						key:Date.now(), 
						checked:false, 
						revised: (revised_charges.find((v)=> v[item.charge_line_item.id]))? true:false, 
						revised_charge: (revised_charges.find((v)=> v[item.charge_line_item.id]))? Object.values(revised_charges.find((v)=> v[item.charge_line_item.id]))[0][0] :null,
						revised_charge_units: (revised_charges.find((v)=> v[item.charge_line_item.id]))? parseFloat(Object.values(revised_charges.find((v)=> v[item.charge_line_item.id]))[0][2]) :0.0,
						notes: (revised_charges.find((v)=> v[item.charge_line_item.id]))? (Object.values(revised_charges.find((v)=> v[item.charge_line_item.id]))[0][1]) :'',
						addNote:false,
            fixed_charge: isNaN(parseFloat(item.charge_line_item.fixed_charge))? 0.0 : parseFloat(item.charge_line_item.fixed_charge)
					});

		});
		//iterating it again to create new total charge 0-0
		chargeLineItemsArray.map(item=> item['new_total_charge'] =  item.revised? (this.state.percentage_unit_types.includes(item.charge_line_item.unit_measure) ? (item.charge_line_item.is_penalty? ((item.revised_charge * item.revised_charge_units/100+item.fixed_charge) * -1) :(item.revised_charge * item.revised_charge_units/100 + item.fixed_charge)) : (item.charge_line_item.is_penalty? (item.revised_charge * item.revised_charge_units+item.fixed_charge) * -1 : item.revised_charge * item.revised_charge_units + item.fixed_charge)) : (item.charge_line_item.total_charge))
	  return chargeLineItemsArray;
	}

	handleAllToggleSelect(e)
  {
    const name = e.target.name;
    const value = e.target.checked;
    let charge_line_items_temp = this.state.charge_line_items;
    charge_line_items_temp.map(item=> item.checked = value);
    let revision_check_temp = this.state.revision_check;
    if(value)
    {
    	charge_line_items_temp.map(item=> revision_check_temp.indexOf(item.charge_line_item.id)=== -1? revision_check_temp.push(item.charge_line_item.id): console.log("This id already exists"))
    }
    else{
    	revision_check_temp = []; //empty the array
    }
    
    this.setState(prevState => ({
      	...prevState,
      	select_all: value,
      	charge_line_items: charge_line_items_temp,
      	revision_check: revision_check_temp,
      	errors:{
      		...prevState.errors,
      		revision_check: revision_check_temp.length ==0 ? 'Please select at least one charge to be revised': ''
      	},
      	
    }));
  }

  selectedRowEditable(e, index)
  {
  	const name = e.target.name;
  	const value = e.target.checked;

  	let charge_line_items_temp = this.state.charge_line_items;
  	charge_line_items_temp[index].checked = value;
  	id = charge_line_items_temp[index].charge_line_item.id;
  	let revision_check_array = this.state.revision_check;
  	let new_array = [];
  	if(value)
  	{
  		if(!revision_check_array.includes(id))
  			new_array = revision_check_array.concat(id)
  	}
  	else
  	{
  		if(revision_check_array.includes(id))
  		{
  			new_array = revision_check_array.filter(item=> item!=id);
  		}
  	}
  	
  	this.setState((prevState)=>({
  		...prevState,
  		charge_line_items: charge_line_items_temp,
  		revision_check: new_array,
  		select_all: new_array.length === charge_line_items_temp.length ? true: false , //check to see if everything is deselected, then select all show also be deselcted
  		errors:{
  			...prevState.errors,
  			revision_check: new_array.length == 0 ? 'Please select at least one charge to be revised':''
  		},
  		showErrors: false
  	}));

  }
  onChangeOfInput(e, index)
  {
  	let name= e.target.name;
  	let value = e.target.value;
  	// 1. Make a shallow copy of the items
  	let items = [...this.state.charge_line_items];
  	// 2. Make a shallow copy of the item you want to mutate
  	let item = {...items[index]};
  	// 3. Replace the property you're intested in
  	item[name] = isNaN(value) ? 0.0 : parseFloat(value);
  	//check if the unit_measure is a % init type, the do the math accordingly
  	let isUnitMeasurePercentVal= this.state.percentage_unit_types.includes(item.charge_line_item["unit_measure"])
  	
  	let fixed_charge = isNaN(parseFloat(item.charge_line_item["fixed_charge"])) ? 0.0 : parseFloat(item.charge_line_item["fixed_charge"]);
  	
  	let total_charge = isUnitMeasurePercentVal ? (parseFloat(item.charge_line_item["units"])*parseFloat(item["revised_charge"])/100 + fixed_charge) :
  						(parseFloat(item.charge_line_item["units"])*parseFloat(item["revised_charge"])+fixed_charge) ;
  	total_charge = item.charge_line_item.is_penalty ? total_charge * -1 : total_charge * 1; //taking care of penalties					
  	total_charge = isNaN(total_charge) ? 0.0 : (total_charge) ;
  	
  	item['new_total_charge'] = item.charge_line_item.is_minimum_charge && item.charge_line_item.total_charge > total_charge ? item.charge_line_item.total_charge : total_charge;
  	// 4. Put it back into our array. 
  	items[index] = item;
  	
  	// 5. Set the state to our new copy
  	this.setState({charge_line_items:items});
  }
 
  onActionButtonClickInRow(action, index)
	{
		
		switch(action)
		{
			case 'toggle_add_hide_notes': this.toggleNotes(index);
			break;
			default:break;
		}
	}
	toggleNotes(index)
	{
		
		let chargeLineItemsArray = this.state.charge_line_items;
		chargeLineItemsArray[index].addNote = !chargeLineItemsArray[index].addNote;
		this.setState((prevState)=> ({...prevState, charge_line_items:chargeLineItemsArray}));
	}
  handleNotesChange(e, index)
  {

  	const name = e.target.name;
  	const value = e.target.value;
  	let items = [...this.state.charge_line_items];
  	// 2. Make a shallow copy of the item you want to mutate
  	let item = {...items[index]};
  	// 3. Replace the property you're intested in
  	item[name] = value? value : '';
  	// 4. Put it back into our array. 
  	items[index] = item;
  	
  	// 5. Set the state to our new copy
  	this.setState({charge_line_items:items});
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
	

	handleDismiss()
  {
    event.preventDefault();
    this.setState({showModalDialog:false});
    this.props.handleDismiss();
  }
  buildRevisionJSON(items)
  {
  	let revision={};
  	//let revision_check_array = this.state.revision_check;
  	items.map((item,index)=>{
  			revision[item.charge_line_item.id] = {
  						'field_name': item.charge_line_item.description,
  						'field_id': item.charge_line_item.id? item.charge_line_item.id.toString() : index.toString(),
  						'current_unit':  item.charge_line_item.unit_measure == "Absolute"? "1.0": item.charge_line_item.units,
  						'requested_unit':  item.charge_line_item.unit_measure == "Absolute"? "1.0": item.charge_line_item.units,
  						'current_unit_measure': item.charge_line_item.unit_measure,
  						'current_value': item.charge_line_item.unit_charge,
  						'notes': this.state.revision_check.includes(item.charge_line_item.id) ? (item.notes): null,
  						'requested_value': this.state.revision_check.includes(item.charge_line_item.id) ? (item.revised_charge != null? item.revised_charge.toString() : (this.state.is_default ? (item.charge_line_item.unit_charge) :"0.00") 
			                          					  ): null
  			}

  		});
   	return sanitize(revision); //remove all null values
  }
  updateRevisedCharges()
  {
  	let chargeable_id = this.props.chargeable_id;
  	let chargeable_type = "TransportOrder";
  	let type = "Charge";
  	let type_id = "2"; //hard coded by default
    let revision_json = this.buildRevisionJSON(this.state.charge_line_items);
  	let update_revised_charges_request = {url:"/uiapi/revision_request_headers/update_weight_revision?chargeable_type=TransportOrder&chargeable_id=".concat(chargeable_id), method: "POST", body: null, id: "update_revised_charges_request"}
  	request = update_revised_charges_request;
  	request.body = {revision: revision_json, revision_check: this.state.revision_check.map(item=> item.toString()), type: type, type_id: type_id}
  	fetchData = new FetchData(request);
  	this.setState({isFetching:true})
		fetchData.execute()
 		 .then(response => {
    		return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
   		})
   		.then(response => {
  
     		if(response.ok) {
               			
      			this.setState({isFetching:false});
                this.props.successfulRevisionOfCharges( response.body.response.message ? response.body.response.message : "Revision submitted successfully");
      			
     		} else {
      			
      			this.setState({isFetching:false});
      			let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
       			this.props.unSuccessfulRevisionOfCharges(apiErrorMsg);
       			

     		}
  		 })
   		.catch(error => {
    
    		console.log(error);
    		this.setState({isFetching:false});
           
     });

  }

  handleSubmit(event)
  {
    
    event.preventDefault();
    if(validateForm(this.state.errors)) {
     this.setState({showErrors:false});
    //update revised charges
    	this.updateRevisedCharges();
     // this.props.handleSubmit();
   
    }
     else{
       this.setState({showErrors: true});
      }

  }

	onRequestMount(resp, requestHadError)
	{
		if(!requestHadError)
		{
			let items =resp.revision_charges_request.response.charges;
			let revised_charges = resp.revision_charges_request.response.field_ids;
			this.setState({charge_line_items: this.buildChargeLineItemsForState(items, revised_charges), field_ids: resp.revision_charges_request.response.field_ids, is_default: resp.revision_charges_request.response.is_default});
		}
	}


	render()
	{
		var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
    var FormControl = ReactBootstrap.FormControl;
    let errorCount = 0;
    Object.keys(this.state.errors).map((error,index)  => ( 
         (this.state.errors[error]!='')?errorCount++ : null ));
    
    var currentTotal = this.calculateSumTotalCharges(this.state.charge_line_items);
    var newTotal = this.state.charge_line_items.map(item => Number(item.new_total_charge)).reduce((accumulator, next) => accumulator + next, 0);
      
		return (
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
					<SXModal dialogClassName={"custom-modal-content"} showAlert={this.state.showModalDialog} title={this.props.modalTitle} handleDismiss={()=> this.handleDismiss()} showOKButton={this.state.isFetching? false: true} onOkClick={(e)=> this.handleSubmit(e)}>
		   		 {this.state.showErrors && errorCount > 0 ? (<ErrorContainer errors={this.state.errors}/>) : null}
			      <h4>{this.props.revisionFor+": "+this.props.service_order_id} </h4>
			      <SXFormHorizontal  hideSubmitButton={true} horizontalValue = "true" >
				    	<Row>
				      	<Col>
				    			<SXTable style={{borderCollapse:'none'}} borderless responsive>
		       					<thead>
		          				<tr>
		            					<th >
		            						<input type="checkbox" id="select_all" name="select_all" checked={this.state.select_all} onChange={(e)=> this.handleAllToggleSelect(e)}/>
		            					</th>
		            					<th >Charge Type</th>
		            					<th >Actual Units</th>
		            					<th >Unit Measure</th>
                          <th colSpan="2" className={'text-center'}>&nbsp;Unit Charge<br/>(<SXCurrency />)</th>
		            					<th >&nbsp;</th>
                          <th >Fixed Charges<br/>(<SXCurrency />)</th>
                          <th colSpan="4" className={'text-center'}>Total<br/>(<SXCurrency />)</th>
		            					<th className={'text-center'}></th>
		            			</tr>
		           				<tr>
		           					<th >&nbsp;</th>
		           					<th >&nbsp;</th>
		           					<th >&nbsp;</th>
		           					<th >&nbsp;</th>
		           					<th >Current</th>
		           					<th colSpan="2">New</th>
		           					<th >&nbsp;</th>
		           					<th colSpan="2">Current</th>
		           					<th colSpan="2">New</th>
		           					<th>&nbsp;</th>

		           				</tr>
		        				</thead>
			          		<tbody>
			            				{this.state.charge_line_items.map((charge_line_item, index) =>
			            				<React.Fragment key={index}> 
			            				
			            				<tr style={{backgroundColor: charge_line_item.revised? ('lightblue'):''}} key={charge_line_item.key}>
			            					<td  >
			            						<input type="checkbox" id={charge_line_item.key+"_checked"} name="checked" checked={charge_line_item.checked} onChange={(e)=> this.selectedRowEditable(e, index)}/>
			            					</td>
		              					<td >
		              					<React.Fragment>
		              					<span>
		              						{charge_line_item.charge_line_item.is_penalty ? (<font color="red">{titleize(charge_line_item.charge_line_item.display_description, false)}</font>)
		              						: (titleize(charge_line_item.charge_line_item.display_description, false))} 
		              						<br/>
	              							{charge_line_item.notes? "(Notes:"+charge_line_item.notes+")":""}<br/>
	              							{charge_line_item.checked && charge_line_item.addNote ? (
	              								<SXFieldGroup 
		              							id={charge_line_item.key+"notes"} 
		                        		name="notes" 
		                        		defaultValue={charge_line_item.notes? charge_line_item.notes:""} 
		                        		type="text" 
		                        		onChange = {(e) =>this.handleNotesChange(e, index)} />): null}
	              						</span>
	              						</React.Fragment>
		              					</td>
		              					<td >
			             						{charge_line_item.charge_line_item.units}
			                      </td>
			                      <td >
			                      	{charge_line_item.charge_line_item.unit_measure != "Absolute" ? charge_line_item.charge_line_item.unit_measure : null }
			                      </td>
			                      <td >
			                      	{(parseFloat(charge_line_item.charge_line_item.unit_charge).toFixed(2))}
			                      </td>
			               				<td colSpan="2">
			              					<input id={charge_line_item.key+"revised_charge"} 
			                          					name="revised_charge" 
			                          					defaultValue={charge_line_item.revised || this.state.revision_check.includes(charge_line_item.charge_line_item.id)? (parseFloat(charge_line_item.revised_charge).toFixed(2)) :( this.state.is_default ? (parseFloat(charge_line_item.charge_line_item.unit_charge).toFixed(2)) :0.00)} 
			                          					type="type" 
			                          					disabled = {!charge_line_item.checked}
			                          					onChange = {(e) =>this.onChangeOfInput(e, index)} />
			               				</td>
			              				<td >
			              					{charge_line_item.charge_line_item.fixed_charge ? parseFloat(charge_line_item.charge_line_item.fixed_charge).toFixed(2) : 0.0.toFixed(2) }
			              				</td>
			                     	<td colSpan="2" >{charge_line_item.charge_line_item.is_minimum_charge?  (<span>{parseFloat(charge_line_item.charge_line_item.total_charge).toFixed(2)} <i className="fa fa-star-of-life tipsy_tag" alt="minimum" title="Minimum Charge" style={{"color": "blue"}}></i></span>) : parseFloat(charge_line_item.charge_line_item.total_charge).toFixed(2)}</td>
			 	              			<td colSpan="2">{charge_line_item.checked && charge_line_item.charge_line_item.is_minimum_charge && ((parseFloat(charge_line_item.new_total_charge)) <= parseFloat(charge_line_item.charge_line_item.total_charge))?  (<span>{parseFloat(charge_line_item.charge_line_item.total_charge).toFixed(2)} <i className="fa fa-star-of-life tipsy_tag" alt="minimum" title="Minimum Charge" style={{"color": "blue"}}></i></span>) : (parseFloat(charge_line_item.new_total_charge)).toFixed(2)}</td>
					              		<td>{charge_line_item.checked? (<AddActionButtonsForRevisionCharges
	              													 rowNum = {index}	
	              													 edit_priveleges={this.props.edit_priveleges}
	              													 showEditNotesButton={charge_line_item.notes ? true:false}
	              													 addNotes={charge_line_item.addNote}
	              													 onActionButtonClick={(action, index)=>this.onActionButtonClickInRow(action, index)}/>):null}
	              						</td>
			            				</tr>
			            				
			            				</React.Fragment>)
													}

			            				<tr key="sum_total">
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td> &nbsp; </td>
			            					<td colSpan="2"> &nbsp; </td>
                            <td ><b>Total (<SXCurrency />)</b></td>
			            					<td colSpan="2">{currentTotal.toFixed(2)}</td>
			            					<td colSpan="2">{newTotal.toFixed(2)}</td>
			            					<td></td>
			            				</tr>
			          				</tbody>
			            </SXTable>
				    		</Col>
				    	</Row>
			    	</SXFormHorizontal>
			  	</SXModal>)}
				</React.Fragment>)}
      </FetchAndRender>
   );
	}
}
const sanitize = (obj) => {
  return JSON.parse(JSON.stringify(obj, (key, value) => {
    return (value === null ? undefined : value);
  }));
};
const AddActionButtonsForRevisionCharges = (props) =>{
	var Button = ReactBootstrap.Button;
	var Row = ReactBootstrap.Row;
	var Col = ReactBootstrap.Col;
	const rowNum = props.rowNum;
	const addNotes = !props.addNotes;
	
	
	const addNotesClassName = props.showEditNotesButton? "fa fa-pencil-alt" : "fa fa-list-alt";
	const hideNotesClassName = "fa fa-list-alt";
	
	var actionButtonList=[{key:'add_notes', action: "toggle_add_hide_notes", title: addNotes? (props.showEditNotesButton? "Edit notes": "Add Notes") : "Hide Notes", className:  addNotes ? addNotesClassName : hideNotesClassName, show:true , privileges:props.edit_priveleges},
                        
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
