class AllProvisionDetails extends React.Component{
	constructor(props)
	{
	  super(props);
	  this.state = {
  	  all_provision_details: [],
      company_list: [],
      status_list: this.props.status_list,
      status: this.props.status_list[0]["value"],
      type:  "RevenueProvisionDetail",
      types: [{label: "Revenue " , value: "RevenueProvisionDetail"}, {label: "Cost " , value: "CostProvisionDetail"}],
      start_date: this.props.from_date,
      end_date: this.props.to_date,
      from_date: this.props.from_date,
      to_date: this.props.to_date,
      facility_id: "nil",
      facilities: [],
      internal_order_id: "nil",
      internal_orders: [],
      show_search: this.props.show_search,
      from_search: false,
      loading: false,
      limit: 50,
      total_count: this.props.total_count,
      update_request: {url: window.location.href},
      facility_request: {url: window.location.href, method: "GET", body: null},
      submit_request: {method:"POST", body: null, id: "submit"},
	  }
    this.get_failities();
    this.get_internal_orders();
	}

  componentWillMount(){
    request = this.state.update_request
    params = {status: this.state.status, type: this.state.type, from_date: this.state.from_date, to_date: this.state.to_date, 
              limit: this.state.limit, facility_id:this.state.facility_id, from_react: true, internal_order_id: this.state.internal_order_id};
    params = HashtoParams(params)
    request.url = request.url.replace(/(all_provision_details).*/,"all_provision_details?").concat(params)
    fetchData = new FetchData(request);
    this.setState({all_provision_details: [],loading: true})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
    })
    .then(response => {
     if(response.ok) {
      $("#select_all").prop("checked", false)
      this.setState({all_provision_details: response.body.all_provision_details, loading: false, from_search: false})
      $("#"+this.state.limit.toString()).prop("checked", true)
     }
     else {
      javascript:location.href = window.location.href;
     }
    })
    .catch(error => {
     console.log(error);
    });
  }

  handleBack(){
    javascript:location.href =  window.location.href.replace(/provision_periods.*/,"provision_periods");
  }

  get_failities(){
    request = this.state.facility_request;
    request.url = request.url.replace(/(all_provision_details|get_facilities_list|get_internal_order_list).*/,"get_facilities_list?type=" + this.state.type)
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
    })
    .then(response => {
      if(response.ok) {
        this.setState({facilities: response.body.facilities});
      }
    })
    .catch(error => {
     console.log(error);
    });
  }

  get_internal_orders(){
    request = this.state.facility_request;
    request.url = request.url.replace(/(all_provision_details|get_facilities_list|get_internal_order_list).*/,"get_internal_order_list")
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
    })
    .then(response => {
      if(response.ok) {
        this.setState({internal_orders: response.body.internal_orders});
      }
    })
    .catch(error => {
     console.log(error);
    });
  }

  handleGroupSelect(id, val){  
    if($("#collapse-filter").is(":visible")){
      $("#transport_order_number").val('') 
      var x = ["status", "from_date", "to_date", "type", "facility_id", "internal_order_id"]
      var a =[]
      for (var i = 0, l = x.length; i < l; i++) {
        if (x[i] == id) {
          a.push(val.value || val.target.value);
        }
        else
        {
          a.push(this.state[x[i]])
        }
      }
      this.setState({status: a[0], from_date: a[1], to_date: a[2], type: a[3], facility_id: (id == "type" ? "nil" : a[4]), internal_order_id: a[5]});
      this.componentWillMount();
      if(["type", "search"].includes(id) ){
        $('#facility_id').val("nil");
        this.get_failities();
      }
    }
  };

  handleClick(count){
    a = [50, 100, 250, 500]
    a.forEach(function(s) {9
    if(count != s){ 
      $("#"+s.toString()).prop("checked", false)
    }else{
      $("#"+s.toString()).prop("checked", true)
    }})
    this.setState({limit: count}, () => {this.componentWillMount();}) 
  }

  handleSubmit(){  
    task_lists = this.state.all_provision_details.filter(function(product) {
      if(product.is_checked == true){ 
        return product;
      }
    });
    if(task_lists.length == 0){
      alertify.error("Item Must be Selected")
    }else{
      request = this.state.submit_request;
      request.url = "/uiapi/provision_manage/"+event.target.id+'.json'
      request.body= {ids: task_lists.map(function(t){ return t.id} )};
      fetchData = new FetchData(request);
      this.setState({loading:true})
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          $("#select_all").prop("checked", false)
          alertify.success(response.body.message);
          this.componentWillMount();
         } else {
          javascript:location.href = window.location.href;
         }
       })
       .catch(error => {
         console.log(error);
       });
     }
  }

  handleSelectAll(){
    if(event.target.checked){
      tasks = this.state.all_provision_details.map(function(task){ 
        task.is_checked = true; 
        $("#"+task.id).prop("checked", true); 
        return task; 
      });
      this.setState({all_provision_details: tasks})
    }else{
      tasks = this.state.all_provision_details.map(function(task){ 
        task.is_checked = false; 
        $("#"+task.id).prop("checked", false);
        return task; 
      });
      this.setState({all_provision_details: tasks})
    }
  }
  handleCheckChieldElement(row){
    if (event.target.checked){
      row.is_checked =true
    }else{
      row.is_checked = false
    }
  }

  handleSearch(){
    value = $("#transport_order_number").val()
    if(value){
      $('#facility_id').val("nil");
      $("#collapse-filter").prop('class', 'collapse hide')
      request.url = request.url.replace(/(all_provision_details).*/,"all_provision_details?transport_order_number=" + value.trim() )
      fetchData = new FetchData(request);
      this.setState({all_provision_details: [],loading: true})
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
      })
      .then(response => {
       if(response.ok) {

        this.setState({all_provision_details: response.body.all_provision_details, loading: false, facility_id: "nil", from_search: true})
        $("#"+this.state.limit.toString()).prop("checked", true)
       }
       else {
        javascript:location.href = window.location.href;
       }
      })
      .catch(error => {
       console.log(error);
      });
    }
  }

  keyPress(e){
      if(e.keyCode == 13){
        this.handleSearch();
      }
   }
	
  render() {
    return (
      <div>    
        <br/>   
        <h2 className="left"> Manage Provisions <a href="#" style={{ color: '#B4593D'}} className="right" onClick={this.handleBack.bind(this)}>« Back</a> </h2><br/>
        <div className="card">
          <div className="card-header">
            {this.state.show_search ? (<span><b>Transaction #:&nbsp;</b>
            <input type="text" id="transport_order_number" onKeyDown={this.keyPress.bind(this)}/>&nbsp;&nbsp;
            <input id="search_submit" name="commit" type="submit" value="search" onClick={this.handleSearch.bind(this)} /></span>) : null}
            <a className="collapse d-block pull-right" data-toggle="collapse" href="#collapse-filter" aria-expanded="true" 
              aria-controls="collapse-collapsed" id="heading-filter" onClick={this.handleGroupSelect.bind(this, 'search')}>
              <i className="fa fa-chevron-down" title = 'Show Filter'></i>
            </a>
          </div>
          <div id="collapse-filter" className="collapse show" aria-labelledby="heading-filter">
            <div className="card-body">
              <form className="full_width three_col">
                <table className="invisible_table" style={{"width": '100%'}}>
                <tbody>
                  <tr><td>&nbsp;</td></tr>
                  <tr>
                    <td style={{"width": '33%'}}>
                      <Chosen id="type" type="groups" items={this.state.types} label={<b>Provision Type: &nbsp;&nbsp; </b>} width="150px"  onChange={this.handleGroupSelect.bind(this, 'type')}/>
                    </td>
                    <td style={{"width": '33%'}}>
                      <Chosen id="status" type="status_list" items={this.state.status_list} label={<b>Provision Status: &nbsp;&nbsp; </b>} width="150px" 
                      onChange={this.handleGroupSelect.bind(this, 'status')} />
                    </td>
                    <td style={{"width": '33%'}}>
                      <Chosen id="internal_order_id" type="internal_orders" items={this.state.internal_orders} label={<b>Internal Order: &emsp; </b>} width="150px" onChange={this.handleGroupSelect.bind(this, 'internal_order_id')}/>
                    </td>
                  </tr>
                  <tr><td>&nbsp;</td></tr>
                  <tr>
                    <td style={{"width": '33%'}}><Chosen id="facility_id" type="facilities" items={this.state.facilities} label={<b>Facility: &emsp;&emsp;&emsp;&emsp;  </b>} width="150px" onChange={this.handleGroupSelect.bind(this, 'facility_id')}/></td>
                    <td style={{"width": '33%'}}><b>Provision Date: </b>&nbsp;&nbsp;&nbsp;&nbsp;
                      <DatePicker id="from_date" width="20%" startAt={this.state.start_date} endAt={this.state.end_date} defaultVal={this.state.from_date} onChange={this.handleGroupSelect.bind(this, 'from_date')}/>
                      <DatePicker id="to_date" width="20%" startAt={this.state.start_date} endAt={this.state.end_date} onChange={this.handleGroupSelect.bind(this, 'to_date')} defaultVal={this.state.to_date} label={<b>&nbsp;To&nbsp; </b>}/>
                    </td> 
                    <td style={{"width": '33%'}}></td>
                  </tr>
                </tbody>
                </table>
                <br/>
              </form>
            </div>
          </div>
        </div>    

        <br/>
        {this.state.from_search ? null : (<span>Rows: &nbsp;50:<input id="50" type="checkbox" onClick={this.handleClick.bind(this, 50)}/>&nbsp;&nbsp;&nbsp;100:
          <input id="100" type="checkbox" onClick={this.handleClick.bind(this, 100)}/> &nbsp;&nbsp;&nbsp;250:
          <input id="250" type="checkbox" onClick={this.handleClick.bind(this, 250)}/> 
            &nbsp;&nbsp;&nbsp;500:<input id="500" value={true} type="checkbox" onClick={this.handleClick.bind(this, 500)}/>
        </span>)}
        {["submit_failed", "revise_failed"].includes(this.state.status) || this.state.from_search ?
        (<span className="right"> 
          <SXButton submitName="Re-Trigger" onClick={this.handleSubmit.bind(this)} id="retrigger_provisions" />&nbsp;&nbsp;
          <SXButton submitName="Close" onClick={this.handleSubmit.bind(this)} id="close_provisions" />
        </span>) : ''}  

        <ProvisionTable className="data zebra" provisions={this.state.all_provision_details || []} loading={this.state.loading} status={this.state.status}
            handleCheckChieldElement={this.handleCheckChieldElement.bind(this)} handleSelectAll={this.handleSelectAll.bind(this)} from_search={this.state.from_search}/>
      </div>
    );
  }
}

class ProvisionTable extends React.Component {
  render() {
    var Spinner = ReactBootstrap.Spinner;
    var Table   = ReactBootstrap.Table;
    from_search = this.props.from_search
    handleCheckChieldElement = this.props.handleCheckChieldElement;
    var provision_list = (this.props.loading ? 
      (
        <React.Fragment><tr><td colSpan="15">&nbsp;<Spinner animation="border" /></td></tr>
        </React.Fragment>
      ) : 
      ( 
        (this.props.provisions.length == 0) ? 
        (<tr><td colSpan='15'><center>No Data Found</center></td></tr>) : 
        this.props.provisions.map(function(product, index) {
          if (product.id.toString().indexOf("") === -1) {
            return;
          }
          return (
              <tr key={product.id}>
                <td>
                  {["submit_failed", "revise_failed"].includes(product.status) ?
                  (<input type="checkbox" id={product.id} onClick={(e)=> handleCheckChieldElement(product)} defaultChecked={product.is_checked}/>) : 
                  (<input type="checkbox" title="Not Failed." alt="Invalid" style={{"color": "orange"}} disabled={true}/>)}
                </td>
                <td>
                  <a href={window.location.href.replace(/provision_periods.*/,"provision_details/"+product.id)} data-popup="true" target="_blank">
                    {dateToYMD(new Date(product.provision_date))}
                  </a>
                </td>
                <td>
                  {product.transport_order_number}
                </td>
                <td>
                  {product.internal_order_number}
                </td>
                <td>
                  {product.facility_code}
                </td>
                <td>
                  {dateToYMD(new Date(product.transaction_date))}
                </td>
                {
                  from_search ? 
                  (
                    <td> {product.type == "RevenueProvisionDetail" ? "Revenue" : "Cost"}</td>  
                  ) : null
                }
                {
                  from_search ? 
                  (
                    <td> {humanize(product.status)}</td>   
                  ) : null
                }
                <td>
                  {product.ref1}
                </td>
                <td>
                  {product.ref2}
                </td>
                <td>
                  {product.ref3}
                </td>
                <td>
                  {product.ref4}
                </td>
                <td>
                  {product.ref5}
                </td>
                <td>
                  {product.ref6}
                </td>
                <td title={product.error_message}>
                  {product.error_message ? product.error_message.substr(0, 80) + "..." : ""}
                </td>
              </tr>
            )
        })
      )
    )   
    return (
       <Table striped hover size="sm" id="manage_provision">
          <thead>
            <tr>
              <th>
                 {(["submit_failed", "revise_failed"].includes(this.props.status) && !from_search) ?
                 (<input id="select_all" type="checkbox" onClick={(e)=> this.props.handleSelectAll(this)}/>) : (<span></span>)}
              </th>
              <th>Provision Date</th>
              <th>Transaction #</th>
              <th>Internal Order #</th>
              <th>Facility Code</th>
              <th>Transaction Date</th>
              { from_search ?
                (
                  <th>Type</th>
                ) : null
              }
              { from_search ?
                (
                  <th>Status</th>
                ) : null
              }
              <th><span id="provision_detail_ref1"><b>Ref1</b></span></th>
              <th><span id="provision_detail_ref2"><b>Ref2</b></span></th>
              <th><span id="provision_detail_ref3"><b>Ref3</b></span></th>
              <th><span id="provision_detail_ref4"><b>Ref4</b></span></th>
              <th><span id="provision_detail_ref5"><b>Ref5</b></span></th>
              <th><span id="provision_detail_ref6"><b>Ref6</b></span></th>
              <th>Error</th>
            </tr>
          </thead>
          <tbody>
            {provision_list}
          </tbody>
        </Table>
    );
  }

}
