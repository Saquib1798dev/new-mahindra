class SXChangeHoldStatusForm extends React.Component{
	constructor(props)
	{
		super(props);
		this.state = {
      		showModalDialog: true,
      		showErrors: false,
          title: this.props.title,
          requests:{ edit_hold_status_request: {url: this.props.controller_name && this.props.method_name ?
                                           ("/uiapi/".concat(this.props.controller_name).concat("/").concat(this.props.id.toString()).concat("/").concat(this.props.method_name).concat("/?parent_type=").concat(this.props.parent_type).concat("&unlock=").concat(this.props.unlock).concat("&type=").concat(this.props.type)) 
                                          : ("/uiapi/hold_type_subscriptions_controller/edit_hold_status/?id=".concat(this.props.id.toString()).concat("&parent_type=").concat(this.props.parent_type).concat("&unlock=").concat(this.props.unlock).concat("&type=").concat(this.props.type)) },
                     },
     		errors:{
       				hold_type:''
      				},
      			hold:{ },
    				date_and_time:getToday(),
    			  parent_type: this.props.parent_type,
            type: this.props.type,
            type_id: this.props.id,
            unlock: this.props.unlock,
            ids: [],      		
            hold_type: {},
            holdTypesList : []
            
      
    		}
	}
	handleDismiss()
	{
 		event.preventDefault();
  	this.setState({showModalDialog:false});
  	this.props.handleDismiss(event);
	}

	handleSubmit()
	{
		event.preventDefault();
		if(validateForm(this.state.errors)) {
   			this.setState({showErrors:false});
  			this.changeHoldStatus();
    }
    else{
     this.setState({showErrors: true});
    }
	}

  buildUpdateHoldStatusBodyJSON()
  {
    let items = this.state.holdTypesList;
    let stateIds = [];
    this.state.ids.forEach(id =>{
      stateIds = stateIds.concat(id.toString());
    });
    var hold_type = {'ids': stateIds};
    var hold = {};
    items.map((item,index)=>{
      if(stateIds.includes(item.id.toString()))
      {
        hold_type[item.id] = {
          'remarks' : item.remarks,
          'date_and_time' : item.date_and_time
        }
        if(item.hold_id && this.state.unlock == true)
        {
          hold[item.id] =  item.hold_id.toString(); 
        }
      }   
    });
    let request_json = {
      'hold_type' : hold_type,
      'parent_type': this.state.parent_type,
      'type': this.state.type,
      'unlock': this.state.unlock.toString(),
      'hold': hold,
      'type_id': this.state.type_id.toString()

    }
    return sanitize(request_json);

  }

  changeHoldStatus()
  {
    let id = this.props.id;
    let controller_name = this.props.controller_name;
    let change_hold_status_request = {url:"/uiapi/".concat(controller_name).concat("/").concat(id).concat("/update_hold_status"), method: "POST", body: null, id: "update_hold_status_request"}
    request = change_hold_status_request;
    request.body = this.buildUpdateHoldStatusBodyJSON(); 
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
       return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
      .then(response => {
    
       if(response.ok) {
                  
        this.props.successfulChangeHoldStatus(response.body.supplementary_service_order);
        
       } else {
        // handle error here
       let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
                  
        this.props.unsuccessfulChangeHoldStatus(apiErrorMsg);
        
       }
     })
     .catch(error => {
      
      console.log(error);
             
     });
     this.setState({showModalDialog:false, isFetching:false});
  }

  listMount(resp, hadError)
  {
    if(!hadError)
    {
      let holdTypesList=[];
      resp.edit_hold_status_request.response.hold_types.map((hold_type, index)=>
        holdTypesList.push({id: hold_type.hold_type.id,
          label: hold_type.hold_type.hold_type, selected: false, remarks:'', date_and_time: new Date(), hold_id: hold_type.hold_type.hold_id}));
        this.setState(prevState=> ({
                      holdTypesList: holdTypesList
        }));
        
    }
  }
  onChangeSelectHoldType(e, index)
  {
  
    let name = e.target.name;
    let value = e.target.checked;
    
    
    // 1. Make a shallow copy of the items
    let items = [...this.state.holdTypesList];
    let stateIds = [...this.state.ids];
    items.forEach(item => {
        if (Number(item.id) === Number(name))
        {
            item.selected = e.target.checked;
            if(item.selected == true)
            {
              if(!stateIds.includes(item.id))
              {
                stateIds = stateIds.concat(item.id);
              }
            }
            else{
                if(stateIds.includes(item.id))
                {
                  var indexOfItemToBeRemoved = stateIds.indexOf(item.id);
                  if(indexOfItemToBeRemoved !==-1 )
                  {
                    stateIds.splice(indexOfItemToBeRemoved, 1);   
                  }
                }
            }
        }

    });
    
    
    // 5. Set the state to our new copy
    this.setState({
      ids: stateIds,
      holdTypesList:items
    });
    
  }

  handleChangeOfInput(e, index, id)
  {
    e.preventDefault();
    let name = e.target.name;
    let value = e.target.value;

    let items = [...this.state.holdTypesList];
    // 2. Make a shallow copy of the item you want to mutate
    let item = {...items[index]};
     
    item[name] = value;
    items[index] = item;

    this.setState({holdTypesList: items})
    
  }


	render()
	{
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;

		return (
      <div>
      <AuthProvider>
       
          <React.Fragment>
          {this.state.showErrors ? (<ErrorContainer errors={this.state.errors}/>) : null}
   
            <FetchAndRender requests={this.state.requests} onMount={(resp,hadError) => this.listMount(resp, hadError)} >
              {({responses, requestHadError}) => (
                  <React.Fragment>
                    {requestHadError ? (                      
                      <div> 
                        {
                          Object.keys(responses).map(k => (
                          responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error.exception.message)}</div>) : null
                          ))
                        } 
                      </div> 
                      ) : (      
                        <div>
                        <SXModal 
                          dialogClassName={"custom-modal-content"}
                          showAlert={this.state.showModalDialog}
                          title={this.state.title}
                          onOkClick={(e)=>this.handleSubmit()}
                          showOKButton={true}
                          handleDismiss={()=>this.handleDismiss()} >
                          <SXFormHorizontal horizontalValue="true" hideSubmitButton={true} >
                            <SXTable borderless responsive="sm" >
                      
                              <tbody>
                                {this.state.holdTypesList.map((hold_type, index) =>
                                  <React.Fragment key={index} > 
                        
                                    <tr key={hold_type.id+"_checkbox"}>
                                      
                                        <td>
                                          <SXCheckBoxGroup id={hold_type.id+"select_hold_type"} 
                                          disabled= {false}
                                          label = {hold_type.label+": "} 
                                          name={hold_type.id}
                                          value={hold_type.id}
                                          checked={hold_type.selected} 
                                          onChange={(e)=> this.onChangeSelectHoldType(e, index)}/>
                                        </td>
                                        <td> &nbsp; </td>
                                    
                            
                                    </tr>

                                     { hold_type.selected ? (
                                      <tr key={hold_type.id + "_details"}>
                                      <td >
                                        <SXMultiLineEdit id={"holdRemarks"+hold_type.id} 
                                         label="Remarks: "
                                         name={"remarks"}
                                         type="textarea" 
                                         onChange = {(e) => this.handleChangeOfInput(e, index, hold_type.id)} />
                                        </td>
                                        <td >
                                        <SXDatePicker mandatory={true} 
                                        showTime={true} 
                                        id={"date_and_time_occurred_at"+hold_type.id}
                                        name="date_and_time" 
                                        defaultVal={new Date()} 
                                        label={<b>Event Time: </b>} 
                                        onChange = {(date) => this.handleChangeOfInput(date, index, hold_type.id)} />
                                        </td>
                                        
                                      </tr> ) : (null)
                                    }
                                   
                                    
                       
                                  </React.Fragment>)
                                }
                              </tbody>
                            </SXTable>

                         </SXFormHorizontal>

                        </SXModal>
                     
                    </div>
                    )}
                  </React.Fragment>

              )}
          </FetchAndRender>
           
          </React.Fragment>
    
      </AuthProvider>
      
      
   
      </div>
      );
      

	}
}


SXChangeHoldStatusForm.defaultProps={
	title: "Change Hold Status"
}