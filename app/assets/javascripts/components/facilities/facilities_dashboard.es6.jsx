class FacilitiesDashboard extends React.Component {
  constructor(props){
    super(props);
    this.state = { selected_customer: "",
                   facility_list: [],
                   facility_list_path: { url: "/uiapi/facilities/get_facility_list" ,method: "GET", body: null, id: "fetch_facilities"},
                   readOnly: true,
                   facility_id: null,
                   loading: false,
                   task: null,
                   showModalDialog: false,
                   can_manage_privilege: this.props.can_manage_privilege
                 }
  }

  handleSubmit(e){
    if(e != undefined){ e.preventDefault();}
    this.setState({showModalDialog: false, task:'view', facility_id: null, loading: true}); 
    sec_cust_text = $("#sec_cust_text").val();
    sec_cust_id  = $("#sec_cust_id").val();
    sec_facility_text = $("#sec_facility_text").val();
    sec_facility_id = $("#sec_facility_id").val();
    city_str      = $('#city').val();
    state_str     = $('#state').val();
    pincode       = $('#pincode').val();
    request = this.state.facility_list_path;
    params = { customer_id: this.state.selected_customer,
               sec_cust_id: sec_cust_id,
               sec_cust_text: sec_cust_text,
               sec_facility_id: sec_facility_id,
               sec_facility_text: sec_facility_text,
               city: city_str,
               state: state_str,
               pincode: pincode
    }
    params = HashtoParams(params);
    request.url = request.url.replace(/get_facility_list\?.*/, "get_facility_list").concat("?").concat(params);
    
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
    })
    .then(response => {
      if (response.ok) {
        this.setState({ facility_list: response.body.facility_list, loading: false})
      }
    })
  }

  toggleReadonly(value){
    this.setState({readOnly: value})
  }

  updateCustomer(obj){
    this.setState({ selected_customer: obj.value })
    if (this.state.selected_customer == "") {
      this.toggleReadonly(true)
    } else {
      this.toggleReadonly(false)
    }
  }

  onActionButtonClick(facility_id)
  {
    if(event != undefined){event.preventDefault();}
    this.setState({showModalDialog: true, task:'edit_facility', facility_id: facility_id});
  }

  handleModalDialogDismiss(e){
    if(e != undefined && e.facility != undefined){
      this.handleSubmit();
    }
    if(event != undefined){ event.preventDefault();}
    this.setState({showModalDialog: false, task:'view', facility_id: null});  
  }

  render() {
    var _warning = this.state.facility_list.length > 250 ? <ExcessDataWarning/> : <tr></tr>
    return(
      <Form className={ "full_width" }>
        <Form.Group controlId="criteria">
          <ReactBootstrap.Row>
            <ReactBootstrap.Col>
              <Form.Label>Primary Customer</Form.Label>
              <Chosen items={ this.props.customer_list } 
                      defaultValue={this.props.selected_customer}
                      onChange={ this.updateCustomer.bind(this) }
                      id="primary_customer"
              />
            </ReactBootstrap.Col>
            <ReactBootstrap.Col>
              <Form.Label>Sec. Customer Name/Code</Form.Label>
              <p style={{display: 'none'}} id="sec_cust_id"/>
              <Form.Control placeholder="Secondary Customer Name/Code"
                            readOnly={this.state.readOnly}
                            data-autocomplete="/auto_completes/customer_name?division=Secondary"
                            id={"sec_cust_text"}
                            data-id-element="#sec_cust_id"
                            type="text"
                            className="ui-autocomplete-input"
                            autoComplete="off"
                            style={{width: '175px'}}
              />
            </ReactBootstrap.Col>
            <ReactBootstrap.Col>
              <Form.Label>Sec. Facility Name/Code</Form.Label>
              <p style={{display: 'none'}} id="sec_facility_id"/>
              <Form.Control placeholder="Secondary Facility Name/Code"
                            readOnly={this.state.readOnly}
                            data-autocomplete="/auto_completes/secondary_facility_name"
                            id={"sec_facility_text"}
                            data-id-element="#sec_facility_id"
                            type="text"
                            className="ui-autocomplete-input"
                            autoComplete="off"
                            style={{width: '175px'}}
              />
            </ReactBootstrap.Col>
            <ReactBootstrap.Col>
              <Form.Label>City</Form.Label>
              <Form.Control placeholder="City"
                            readOnly={this.state.readOnly}
                            data-autocomplete="/auto_completes/city"
                            id={"city"}
                            type="text"
                            className="ui-autocomplete-input"
                            autoComplete="off"
                            style={{width: '175px'}}
              />
            </ReactBootstrap.Col>
            <ReactBootstrap.Col>
              <Form.Label>State</Form.Label>
              <Form.Control placeholder="State"
                            readOnly={this.state.readOnly}
                            data-autocomplete="/auto_completes/state"
                            id={"state"}
                            type="text"
                            className="ui-autocomplete-input"
                            autoComplete="off"
                            style={{width: '175px'}}
              />
            </ReactBootstrap.Col>
            <ReactBootstrap.Col>
              <Form.Label>PinCode</Form.Label>
              <Form.Control placeholder="Pincode"
                            readOnly={this.state.readOnly}
                            data-autocomplete="/auto_completes/pin"
                            id={"pincode"}
                            type="text"
                            className="ui-autocomplete-input"
                            autoComplete="off"
              />
            </ReactBootstrap.Col>
          </ReactBootstrap.Row>
          <SXButton submitName="Search" onClick={this.handleSubmit.bind(this)}></SXButton>
        </Form.Group>
        <SXTable className={"invisible_table"} style={{width: "100%"}}>
          <tbody>
            { _warning }
          </tbody>
        </SXTable>
        <FacilityDetailTable facility_list={ this.state.facility_list } facility_id={this.state.facility_id} loading={this.state.loading}
        task={this.state.task} showModalDialog={this.state.showModalDialog} onActionButtonClick={(action)=>this.onActionButtonClick(action)} handleModalDialogDismiss={(action) => this.handleModalDialogDismiss(action)}
        can_manage_privilege={this.state.can_manage_privilege} 
        />
      </Form>
    );
  }
}

class ExcessDataWarning extends React.Component {
  render(){
    return(
      <tr>
        <td colSpan={'6'}>
          <Alert variant="primary">
            <center><h2>{ "Search returned more than 250 results, Please refine your search criteria for better results." }</h2></center>
          </Alert>
        </td>
      </tr>
    );
  }
}

class FacilityDetailTable extends React.Component {
  render() {
    var Spinner = ReactBootstrap.Spinner;
    var can_manage_privilege = this.props.can_manage_privilege;
    onActionButtonClick = this.props.onActionButtonClick.bind(this);
    handleModalDialogDismiss = this.props.handleModalDialogDismiss.bind(this);
    var _facility = this.props.facility_list.length == 0 ? <NoDataRow/>
                                                         : this.props.facility_list.map(function(f) {
                                                             return <FacilityDetailRow facility={f} key={f.id} can_manage_privilege={can_manage_privilege} onActionButtonClick={onActionButtonClick} handleModalDialogDismiss={handleModalDialogDismiss} />
                                                           })
                                                         
    return (
      <SXTable className={ "invisible_table"} style={{width: "100%"}}>
        <thead>
          <tr>
            <th>Company Name</th>
            <th>Facility Name</th>
            <th>Code</th>
            <th>Address</th>
            <th>City</th>
            <th>State</th>
            <th>Pincode</th>
            {this.props.can_manage_privilege ? (<th></th>) : null}
          </tr>
        </thead>
          {this.props.loading ? 
            (<tbody><React.Fragment><tr><td></td><td></td><td></td><td>
             &nbsp;<Spinner animation="border" /></td>
              <td></td><td></td><td></td></tr>
              </React.Fragment></tbody>) : 
            (<tbody> {this.props.showModalDialog ? (<SXEditFacilityForm
                                            id={this.props.facility_id}
                                            controller_name={"facilities"}
                                            method_name = {"get_facility_json"}
                                            handleDismiss={handleModalDialogDismiss}
                                          />) : null}
           {_facility}</tbody> )}
      </SXTable>
    );
  }
}

class FacilityDetailRow extends React.Component {
  
  render() {
    var deactivate_icon = this.props.facility.company_active.toString() == 'true' ? <DeactivateIcon/> : ""
    return (
      <tr>
        <td>{this.props.facility.company_name} {this.props.facility.company_code} {deactivate_icon }</td>
        <td>{this.props.facility.name}</td>
        <td>{this.props.facility.code}</td>
        <td>{this.props.facility.address}</td>
        <td>{this.props.facility.city}</td>
        <td>{this.props.facility.state}</td>
        <td>{this.props.facility.pincode}</td>
        {this.props.can_manage_privilege ?
        (<td>
        <SXActionButton className="fa fa-edit" title="Edit Facility" onActionButtonClick={this.props.onActionButtonClick.bind(this, this.props.facility.id)} handleModalDialogDismiss={this.props.handleModalDialogDismiss.bind(this)} /></td>) : null}
      </tr>
    );
  }
}

class DeactivateIcon extends React.Component {
  render() {
    return (
      <i className="fa fa-circle tipsy_tag" alt="Deactivated" title="Deactivated" style={{"color": "red"}}/>
    );
  }
}

class NoDataRow extends React.Component {
  render() {
    return (
      <tr>
        <td colSpan={'6'}>
          <center>No Data Found</center>
        </td>
      </tr>
    );
  }
}

class SXEditFacilityForm extends React.Component{
  constructor(props)
  {
    super(props);
    this.state = {
          showModalDialog: true,
          showErrors: false,
          company_name: '',
          requests:{ facilities_request: {url: this.props.controller_name && this.props.method_name ? ("/uiapi/".concat(this.props.controller_name).concat("/").concat(this.props.id.toString()).concat("/").concat(this.props.method_name) ) :("/uiapi/facilities/".concat(this.props.facility_id.toString())) },
                     },
        errors:{
              event_type:''
              },
            facility:{name:'',code:'',address_line1: '',address_line2 :'',address_line3:'',city:'',
              state:'',pin: '',tin: '',gst_no: '',facility_ref1:'',facility_ref2:'',facility_ref3:'',
              attr_lat:'',attr_lng:''
            }   
        }
  }
  handleDismiss()
  {
    this.props.handleDismiss();
    if(event != undefined){event.preventDefault();}
    this.setState({showModalDialog:false});
  }

  handleSubmit()
  {
    if(event != undefined){event.preventDefault();}
    if(validateForm(this.state.errors)) {
        this.setState({showErrors:false});
        //supplementary service order execution
        this.recordEvent();
  }
   else{
     this.setState({showErrors: true});
    }
  }

  recordEvent()
  {
    let id = this.props.id;
    let controller_name = this.props.controller_name;
    let record_update_request = {url:"/uiapi/".concat(controller_name).concat("/").concat(id).concat("/update_facility"), method: "POST", body: null, id: "update_facility_request"}
    request = record_update_request;
    for(var key in this.state.facility){  
      items = this.state.facility;
      key_node = document.getElementsByName(key.toString())
      if(key_node == undefined || key_node.length == 0){ continue;}
      items[key] = key_node[0].value;
      this.setState({facility: items});
    }
    request.body = {facility:this.state.facility}; 
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
      .then(response => {
       return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
      .then(response => {
    
       if(response.ok) {
        alertify.success("Successfully Updated.");
        this.props.handleDismiss(response.body);
          // successfulRecordingOfEvent.bind(this, response.body);
       } else {
        // handle error here
         let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));
         alertify.error(apiErrorMsg);
         this.props.handleDismiss(apiErrorMsg);  
        // unsuccessfulRecordingOfEvent.bind(this, apiErrorMsg);
       }
     })
     .catch(error => {
      console.log(error);
     });
     this.setState({showModalDialog:false});
  }

  listMount(resp, hadError)
    {
      if(!hadError)
      {
        this.setState(prevState=> ({
          company_name: resp.facilities_request.response.company_name,
          facility: resp.facilities_request.response.facility  
          }));
      }
  }

  LonChange(){}

  render()
  {
    var Row = ReactBootstrap.Row;
    var Col = ReactBootstrap.Col;
    var FormLabel = ReactBootstrap.FormLabel;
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
                      ) : ( <div>
                              <SXModal showAlert={this.state.showModalDialog}
                                              title={("Company: " + this.state.company_name)}
                                              className={"ui-front"}
                                              onOkClick={(e)=>this.handleSubmit()}
                                              showOKButton={true}
                                              handleDismiss={()=>this.handleDismiss()} >
                                <SXFormHorizontal horizontalValue="true" hideSubmitButton={true} >
                                <Row>
                                  <Col id="dashboard_name">
                                    <SXFieldGroup id="name" label="Name: "
                                     name={"name"}
                                     mandatory={true}
                                     defaultValue={this.state.facility.name}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                   <Col id="dashboard_code">
                                    <SXFieldGroup id="code" label="Code: "
                                     name={"code"}
                                     defaultValue={this.state.facility.code}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                </Row>
                                <Row>
                                  <Col id="dashboard_address_line1">
                                    <SXFieldGroup id="address_line1" label="Address Line1: "
                                     name={"address_line1"}
                                     defaultValue={this.state.facility.address_line1}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                  <Col id="dashboard_facility_ref1">
                                    <SXFieldGroup id="facility_ref1" label="Ref1: "
                                     name={"facility_ref1"}
                                     defaultValue={this.state.facility.facility_ref1}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>     
                                </Row>

                                <Row>
                                  <Col id="dashboard_address_line2">
                                    <SXFieldGroup id="address_line2" label="Address Line2: "
                                     name={"address_line2"}
                                     defaultValue={this.state.facility.address_line2}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                  <Col id="dashboard_facility_ref2">
                                    <SXFieldGroup id="facility_ref2" label="Ref2: "
                                     name={"facility_ref2"}
                                     defaultValue={this.state.facility.facility_ref2}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                </Row>
                                <Row>
                                  <Col id="dashboard_address_line3">
                                    <SXFieldGroup id="address_line3" label="Address Line3: "
                                     name={"address_line3"}
                                     defaultValue={this.state.facility.address_line3}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                  <Col id="dashboard_facility_ref3">
                                    <SXFieldGroup id="facility_ref3" label="Ref3: "
                                     name={"facility_ref3"}
                                     defaultValue={this.state.facility.facility_ref3}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                </Row>
                                <Row>
                                  <Col id="dashboard_tin">
                                    <SXFieldGroup id="tin" label="PAN#: "
                                     name={"tin"}
                                     defaultValue={this.state.facility.tin}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                  <Col id="dashboard_gst_no">
                                    <SXFieldGroup id="gst_no" label="GST#: "
                                     name={"gst_no"}
                                     defaultValue={this.state.facility.gst_no}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                </Row>  
                                <Row>
                                  <Col id="dashboard_attr_lat">
                                    <SXFieldGroup id="attr_lat" label="Latitude: "
                                     name={"attr_lat"}
                                     defaultValue={this.state.facility.attr_lat}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                  <Col id="dashboard_attr_lng">
                                    <SXFieldGroup id="attr_lng" label="Longitude: "
                                     name={"attr_lng"}
                                     defaultValue={this.state.facility.attr_lng}
                                     onChange={this.LonChange}
                                     type="text" />
                                  </Col>
                                </Row>                                 
                                <Row>
                                  <Col id="dashboard_city">
                                    <div className="form-group">
                                    <Row>
                                    <FormLabel column sm="4">City<span className="crimson tipsy_tag" >* </span></FormLabel>
                                    <div className="col-sm-8">
                                    <Form.Control placeholder="City"
                                                  readOnly={this.state.readOnly}
                                                  data-autocomplete="/auto_completes/city"
                                                  id={"new_city"}
                                                  name={"city"}
                                                  type="text"
                                                  defaultValue={this.state.facility.city}
                                                  data-update-elements= '{"state": "#new_state"}'
                                                  className="ui-autocomplete-input"
                                                  autoComplete="off"
                                                  required={true}
                                                  column sm="8"
                                    /></div>
                                    </Row>
                                    </div>
                                  </Col>
                                  <Col id="dashboard_state">
                                    <div className="form-group">
                                    <Row>
                                    <FormLabel column sm="4" >State<span className="crimson tipsy_tag" >* </span></FormLabel>
                                    <div className="col-sm-8">
                                    <Form.Control placeholder="State"
                                                  readOnly={this.state.readOnly}
                                                  data-autocomplete="/auto_completes/state"
                                                  id={"new_state"}
                                                  name={"state"}
                                                  type="text"
                                                  defaultValue={this.state.facility.state}
                                                  className="ui-autocomplete-input"
                                                  autoComplete="off"
                                                  required={true}
                                                  column sm="8"
                                    /></div>
                                    </Row>
                                    </div>
                                  </Col>
                                </Row>
                                <Row>
                                  <Col id="dashboard_pin">
                                    <div className="form-group">
                                    <Row>
                                    <FormLabel column sm="4">Pincode<span className="crimson tipsy_tag" >* </span></FormLabel>
                                    <div className="col-sm-8">
                                    <Form.Control placeholder="Pincode"
                                                  readOnly={this.state.readOnly}
                                                  data-autocomplete="/auto_completes/pin"
                                                  id={"new_pincode"}
                                                  name={"pin"}
                                                  defaultValue={this.state.facility.pin}
                                                  data-update-elements= '{"state": "#new_state", "city": "#new_city"}'
                                                  type="text"
                                                  className="ui-autocomplete-input"
                                                  autoComplete="off"
                                                  column sm="8"
                                                  required={true}
                                    /></div>
                                    </Row>
                                    </div>
                                  </Col>
                                  <Col>
                                    <div className="form-group">
                                    <Row><FormLabel column sm="4"></FormLabel><div className="col-sm-8"></div></Row>
                                    </div>
                                  </Col>
                                </Row>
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