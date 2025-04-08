class ManageInvoices extends React.Component {

  constructor(props) {
    super(props);
    this.state = {};
    this.state.items = this.props.items,
    this.state.value = "",
    this.state.error = null
    this.state.type = this.props.type;
    this.state.request = {url: window.location.href, method:"GET", body: null, id: "manage_invoices"};
    this.state.update_request = {method:"POST", body: null, id: "submit"};
    this.state.from_date = this.props.from_date;
    this.state.to_date = this.props.to_date;
    this.state.invoice_group = this.props.invoice_group;
    this.state.groups = this.props.group_list;
    this.state.status = this.props.status;
    this.state.company_list = this.props.company_list;
    this.state.company_id = this.props.company_id;
    this.state.facility_list = this.props.facility_list
    this.state.facility_id = this.props.facility_id
    this.state.invoices = [];
    this.state.status_list = this.props.status_list;
    this.state.email_privilege = this.props.email_privilege;
    this.state.customer_invoices_privilege = this.props.customer_invoices_privilege;
    this.state.vendor_invoices_privilege = this.props.vendor_invoices_privilege;
    this.state.internal_invoices_privilege = this.props.internal_invoices_privilege;
    this.state.can_submit_invoices_privilege = this.props.can_submit_invoices_privilege;
    this.state.can_prepare_invoices_privilege = this.props.can_prepare_invoices_privilege;
    this.state.can_reverse_invoices_privilege = this.props.can_reverse_invoices_privilege;
    this.state.invoice_list = [];
    this.state.select_all_checkbox = false;
    this.handleGroupSelect = this.handleGroupSelect.bind(this);
    this.state.includePodZip = false;
    this.state.updateInvoiceDateOnSubmit = false;
    this.state.updateInvoiceDateOnPrepare = false;
    this.state.list_count = this.props.list_count;
    this.state.numbers = this.props.numbers;
    this.state.currentPage = 1;
    this.state.invoicesPerPage = this.props.list_count;
    this.state.common_sp_facility_id = this.props.common_sp_facility_id;
    this.state.common_sp_facility_list = this.props.common_sp_facility_list;
  }
  componentWillMount(){
      request = this.state.request;
      params = {company_id: this.state.company_id, invoice_group: this.state.invoice_group, status: this.state.status, from_date: this.state.from_date, to_date: this.state.to_date, type: this.state.type, facility_id: this.state.facility_id, common_sp_facility_id: this.state.common_sp_facility_id , numbers: this.state.numbers };
      params = HashtoParams(params)
      request.url = window.location.href.replace(/manage_invoices.*/,"fetch_invoices?").concat(params)
      fetchData = new FetchData(request);
      this.setState({loading: true, isFetching:true});
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
          $("#select_all").prop("checked", false)
          // invoice_groups = response.body.invoices.filter(function(invoice){
          //   if( invoice.group != null){
          //     return invoice;
          //   }
          // }).map(function(invoice){
          //   return {label: invoice.group, value: invoice.group}
          // })
          // invoice_groups.unshift({label: "Select All " , value: "nil"})
          // a =[];
          // invoice_groups.forEach(function(loc){
          //  x = false
          //  a.find(function(l){ if(l.label == loc.label){ x = true;}})
          //  if (!x){
          //   a.push(loc)
          //  }
          // })
          // this.setState({isFetching: false, invoices: response.body.invoices, invoice_list: response.body.invoices, loading: false, groups: a})
          this.setState({isFetching: false, invoices: response.body.invoices, invoice_list: response.body.invoices, loading: false, currentPage: 1})
          // this.handleClick(50);
         } 
         else {
          javascript:location.href = window.location.href;
         }
       })
       .catch(error => {
         console.log(error);
       });
  }

  handleGroupSelect(id, val){
    var x = ["company_id", "status", "from_date", "to_date",  "type", "list_count", 'facility_id', 'numbers']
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
    this.setState({company_id: a[0], status: a[1], from_date: a[2], to_date: a[3], type: a[4], list_count: a[5], facility_id: a[6], numbers: a[7]}, () => {this.componentWillMount()});
  };

  handleInvoiceGroupSelect(val){
      if(val.value == 'nil'){
        // this.handleClick(this.state.list_count)
        task_list = this.state.invoices.slice()
      }
      else{
        value = val.value
        tasks = this.state.invoices
        task_list = tasks.filter(function(task){
          if(task.group == value){
            return task;
          }
        })
      }
      this.setState({invoice_list: task_list})
  }
  handleClick(count){
    // a = [50, 100, 250, 500]
    // a.forEach(function(s) {
    // if(count != s){ 
    //   $("#"+s.toString()).prop("checked", false)
    // }else{
    //   $("#"+s.toString()).prop("checked", true)
    // }})
    
    // if($("#group_id").val() == "nil" || $("#group_id").val() == null)
    // {
    //   all_tasks = this.state.invoices.slice()
    // }
    // else
    // {
    //   all_tasks = this.state.invoice_list.slice()
    // }
    // // tasks = all_tasks.splice(0, count);
    // this.setState({list_count: count});
    // this.componentWillMount();
  }
  handleCheckChieldElement(row){
    if (event.target.checked){
      row.is_checked =true
    }else{
      row.is_checked = false
    }
  }
  handleSelectAll(){
    if(event.target.checked){
      tasks = this.state.status == 'prepared' ? 
          this.state.invoice_list.map(function(task){ if(task.can_submit == true && task.revision_pending != true && task.invalid_customer_gst != true && task.invalid_vendor_gst != true && task.facility_in_hold != true && task.check_book_closure == true){task.is_checked = true}; return task; }) :
          this.state.invoice_list.map(function(task){ task.is_checked = true; return task; }) 
      this.setState({invoice_list: tasks})
      this.setState({select_all_checkbox: true})
    }else{
      tasks = this.state.invoice_list.map(function(task){ task.is_checked = false; return task; })
      this.setState({invoice_list: tasks})
      this.setState({select_all_checkbox: false})
    }

  }
   onAlertDismiss(e){
    this.setState({mail_show: false})
    this.setState({submit_show: false})
    this.setState({prepare_show: false})
  }
  handleBack(){
    if( this.state.type == 'customer'){
      javascript:location.href =  window.location.href.replace(/invoices.*/,"invoices?type=customer");
    } else if (this.state.type == 'internal'){
      javascript:location.href =  window.location.href.replace(/invoices.*/,"invoices?type=internal");
    }
    else{
      javascript:location.href =  window.location.href.replace(/invoices.*/,"invoices?type=vendor");
    }
  }
  handleSubmit(val){
    event.preventDefault();
    target = val.target.id;
    total_invoice_selected = this.state.invoice_list.filter(function(product) {
      if(product.is_checked == true ){ 
        return product;
      }
    });
    task_lists = this.state.invoice_list.filter(function(product) {
      if(product.is_checked == true && ((val.target.id != "ask_email" && val.target.id != "email_invoices") || product.can_email) ){ 
        return product;
      }
    });
    if(task_lists.length > 50){
      alertify.error("Selection limit exceeded! Choose 50 or fewer invoices to proceed.")
    }
    else if(task_lists.length == 0){
      alertify.error("Invoices Must be Selected")
    }else{
      if(val.target.id == 'ask_email'){
        this.setState({mail_show: true})
      }
      else if(val.target.id == 'ask_submit'){
        this.setState({submit_show: true})
      }
      else if(val.target.id == 'ask_prepare')
      {
        this.setState({prepare_show: true})
      }
      else{
        this.setState({mail_show: false, submit_show: false, isFetching:true, prepare_show: false})
        request = this.state.update_request;
        request.id = val.target.id
        request.url = "/uiapi/bulk_invoice_manage/"+val.target.id+'.json'
        if(val.target.id == 'email_invoices'){
          var email = this.state.items;
          request.body= {bulk_invoice_manage: {email: email, invoice_list_ids: task_lists.map(function(t){ return t.id}), include_pod_zip_in_email: this.state.includePodZip}};
        }
        else if(val.target.id == 'submit_invoices'){
          var submitted_at = $('#datepicker-submitted_at').val()
          var notes = $('#notes').val()
          var invoice_date_on_submit = this.state.updateInvoiceDateOnSubmit ?  $('#datepicker-update_invoice_date_on_submit').val() : null;
          request.body= {bulk_invoice_manage: {occurred_at: submitted_at, additional_notes: notes,  invoice_date: invoice_date_on_submit, invoice_list_ids: task_lists.map(function(t){ return t.id})}};
        }
        else if(val.target.id == 'prepare_invoices')
        {
          var invoice_date_on_prepare = this.state.updateInvoiceDateOnPrepare ?  $('#datepicker-update_invoice_date_on_prepare').val() : null;
          var varDate = invoice_date_on_prepare ? new Date(invoice_date_on_prepare) : null; 
          var today = new Date();
          if(this.state.updateInvoiceDateOnPrepare && varDate && varDate > today)
          {
              if (window.confirm('Invoice Date is greater than current date. Are you sure you want to prepare invoices?')) 
              {  
                //do nothing here
              }
              else {
                //invoices are not prepared
                this.componentWillMount();
              }
          }
          request.body= {bulk_invoice_manage: {invoice_date: invoice_date_on_prepare, invoice_list_ids: task_lists.map(function(t){ return t.id})}};
        }
        else if(val.target.id == "revise_invoices"){
          var submitted_at = $('#datepicker-submitted_at').val()
          var notes = $('#notes').val()
          var invoice_date_on_submit = this.state.updateInvoiceDateOnSubmit ?  $('#datepicker-update_invoice_date_on_submit').val() : null;
          request.body= {bulk_invoice_manage: {occurred_at: submitted_at, additional_notes: notes,  invoice_date: invoice_date_on_submit, invoice_list_ids: task_lists.map(function(t){ return t.id})}};
        }
        else{
        request.body= {bulk_invoice_manage: {invoice_list_ids: task_lists.map(function(t){ return t.id})}};
        }
        fetchData = new FetchData(request);
        fetchData.execute()
        .then(response => {
          return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
         })
         .then(response => {
          if(response.ok) {
            $("#select_all").prop("checked", false);
            if(target == 'email_invoices'){
              message = response.body.message + " Out of " + total_invoice_selected.length.toString() + " Invoices Mailed successfully"
              alertify.success(message);
            }else{
              alertify.success(response.body.message);
            }
            //componentWillMount();
            javascript:location.href = window.location.href
          }
          else{
            if(response.body.exception)
              alert(response.body.exception.message)
            javascript:location.href = window.location.href
          }
         })
         .catch(error => {
            console.log(error);
            javascript:location.href = window.location.href
         });
       }
     }
  }
  
  handleChange(evt){
    
    let name = evt.target.name;
    let value = evt.target.value;
  
    var result = value.replace(/\s/g, "").split(/,|;/); 
    var emails = [];
    for(var i = 0; i< result.length; i++)
    {
      if (result[i] && this.isValid(result[i]))
      {
          emails.push(result[i])
      }
      else{
        emails = [];
        break;
      }
    
    }
    if(emails.length > 0 )
    {
        this.setState(prevState => ({
          ...prevState,
          items: emails,
          error : null,
          value: ""

        }));
    }
  }
  isValid(email) {
    let error = null;

    /*if (this.isInList(email)) {
      error = `${email} has already been added.`;
    }*/

    if (!this.isEmail(email)) {
      error = `${email} is not a valid email address.`;
    }

    if (error) {
      this.setState({ error });

      return false;
    }

    return true;
  }

  isInList(email) {
    return this.state.items.includes(email);
  }


  isEmail(email) {
    //return /[\w\d\.-]+@[\w\d\.-]+\.[\w\d\.-]+/.test(email);
    let regEx = /^(([^<>()\[\]\\.,;:\s@"]+(\.[^<>()\[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$/;
    return regEx.test(email);

  }
  onChangeOfIncludePodZip(e)
  {
    let value = e.target.checked;
    this.setState({
      includePodZip: value
    });
  }
  onChangeInvoiceDateOnSubmit(e)
  {
    let value = e.target.checked;
    this.setState({
      updateInvoiceDateOnSubmit: value
    });
  }
  onChangeInvoiceDateOnPrepare(e)
  {
     let value = e.target.checked;
    this.setState({
      updateInvoiceDateOnPrepare: value
    });
  }
  updateDataOnSort(sortedData)
  {
    this.setState({invoice_list: sortedData});
  }

  handleGroupSelectFilter(values){
    var x = ["company_id", "status", "from_date", "to_date",  "type", "list_count", 'facility_id', 'numbers', 'common_sp_facility_id', 'invoice_group']
    var a =[]
    for (var i = 0, l = x.length; i < l; i++) {
      a.push(values[x[i]] !== undefined ? values[x[i]] : this.state[x[i]]);
    }
    this.setState({company_id: a[0], status: a[1], from_date: a[2], to_date: a[3], type: a[4], list_count: a[5], facility_id: a[6], numbers: a[7], common_sp_facility_id: a[8], invoice_group: a[9]}, () => {this.componentWillMount()});
  };

  handleFilterFormSubmit(event) {
    event.preventDefault();
    const formData = new FormData(event.target);

    let values = {};
    for (let [key, value] of formData.entries()) {
      values[key] = value;
    }
    this.handleGroupSelectFilter(values);
  }

  handlePageSize(id, val){
    const count = val.value || val.target.value;
    this.setState({list_count: count, invoicesPerPage: count});
  };

  handlePageClick(pageNumber) {
    this.setState({currentPage: pageNumber});
  };

  renderPageNumbers(){
    const currentPage = this.state.currentPage;
    const invoicesPerPage = this.state.invoicesPerPage;
    const totalInvoices  = this.state.invoice_list.length;
    const totalPages = Math.ceil(totalInvoices / invoicesPerPage);
    const pageNumbers = [];

    if (totalPages <= 6) {
      for (let i = 1; i <= totalPages; i++) {
        pageNumbers.push(i);
      }
    } else {
      if (currentPage <= 4) {
        pageNumbers.push(1, 2, 3, 4, 5, '...', totalPages);
      } else if (currentPage > totalPages - 4) {
        pageNumbers.push(1, '...', totalPages - 4, totalPages - 3, totalPages - 2, totalPages - 1, totalPages);
      } else {
        pageNumbers.push(1, '...', currentPage - 1, currentPage, currentPage + 1, '...', totalPages);
      }
    }

    return pageNumbers.map((number, index) =>
      number === '...' ? (
        <span key={index} className="pagination-ellipsis">…</span>
      ) : (
        <span key={index} className={`page-number ${currentPage === number ? 'active' : ''}`} onClick={() => this.handlePageClick(number)}>
          {number}
        </span>
      )
    );
  };

  render() {

    // Get current invoices
    const indexOfLastInvoice = this.state.currentPage * this.state.invoicesPerPage;
    const indexOfFirstInvoice = indexOfLastInvoice - this.state.invoicesPerPage;
    const currentInvoices = this.state.invoice_list.slice(indexOfFirstInvoice, indexOfLastInvoice);

    return (
      <div className="">
        
        <SelectionList company_id={this.state.company_id} company_list={this.state.company_list} facility_list={this.state.facility_list} from_date={this.state.from_date} to_date={this.state.to_date}
         common_sp_facility_id={this.state.common_sp_facility_id} common_sp_facility_list={this.state.common_sp_facility_list} invoice_group={this.state.invoice_group}
         handleInvoiceGroupSelect={this.handleInvoiceGroupSelect.bind(this)} groups={this.state.groups} status_list={this.state.status_list}  numbers={this.state.numbers}
         handleGroupSelect={this.handleGroupSelect.bind(this) } type={this.state.type} handleBack={this.handleBack.bind(this)} handleFilterFormSubmit={this.handleFilterFormSubmit.bind(this)}/>
        <br/>
        <span>Rows: &nbsp;50:<input id="50" value={50} type="checkbox" onChange={this.handlePageSize.bind(this, 'list_count')} checked={this.state.list_count == 50}/>&nbsp;&nbsp;&nbsp;100:
          <input id="100" value={100} type="checkbox" onChange={this.handlePageSize.bind(this, 'list_count')} checked={this.state.list_count == 100}/> &nbsp;&nbsp;&nbsp;250:
          <input id="250" value={250} type="checkbox" onChange={this.handlePageSize.bind(this, 'list_count')} checked={this.state.list_count == 250}/> 
            &nbsp;&nbsp;&nbsp;500:<input id="500" value={500} type="checkbox" onChange={this.handlePageSize.bind(this, 'list_count')} checked={this.state.list_count == 500}/>
        </span>
        <Showmail showAlert={this.state.mail_show} title="Alert" handleDismiss={(e)=> this.onAlertDismiss(e)} handleSubmit={(e)=> this.handleSubmit(e)} 
          items={this.state.items} includePodZip={this.state.includePodZip} onChangeOfIncludePodZip = {(e) => this.onChangeOfIncludePodZip(e)} 
                error={this.state.error} 
                value={this.state.value} 
                handleChange={this.handleChange.bind(this)} 
                
        />
        <ShowSubmit showAlert={this.state.submit_show} 
          title="Alert" 
          handleDismiss={(e)=> this.onAlertDismiss(e)} 
          handleSubmit={(e)=> this.handleSubmit(e)}
          onChangeInvoiceDateOnSubmit = {(e) => this.onChangeInvoiceDateOnSubmit(e)} 
          updateInvoiceDateOnSubmit = {this.state.updateInvoiceDateOnSubmit}
        />
        <ShowPrepare showAlert={this.state.prepare_show} title="Prepare Invoices" handleDismiss={(e)=> this.onAlertDismiss(e)} handleSubmit={(e)=> this.handleSubmit(e)}
                    onChangeInvoiceDateOnPrepare = {(e) => this.onChangeInvoiceDateOnPrepare(e)} updateInvoiceDateOnPrepare = {this.state.updateInvoiceDateOnPrepare}/>
        <InvoiceHead className="data zebra"
        invoice_list={currentInvoices}
        type={this.state.type}
        loading={this.state.loading}
        handleSelectAll={(e)=>this.handleSelectAll.bind(this)}
        handleCheckChieldElement={this.handleCheckChieldElement.bind(this)}
        updateDataOnSort = {(sortedData)=> this.updateDataOnSort(sortedData)}
        select_all_checkbox={this.state.select_all_checkbox}
        />
        <div>
        {
          <div className="pagination-container">
            {
              this.state.invoice_list.length > this.state.invoicesPerPage ? this.renderPageNumbers() : ""
            }
          </div>
        }
        { this.state.invoice_list.length > 0 ?
          (<span >
             {this.state.status == "submitted" && this.state.email_privilege == true ? (<span className="button"><button id="ask_email" type="submit" onClick= {this.handleSubmit.bind(this)}>Email Invoices</button></span>) : ""}
             {this.state.status == "prepared" && this.state.can_submit_invoices_privilege == true ?(<span className="button"><button id="ask_submit" type="submit" onClick= {this.handleSubmit.bind(this)}>Submit Invoices</button></span>) : ""}
             {this.state.status == "in_progress" && this.state.can_prepare_invoices_privilege ? (<span className="button"><button id="ask_prepare" type="submit" onClick= {this.handleSubmit.bind(this)}>Prepare Invoices</button></span>) : ""}

             {this.state.status == "submitted" ? (<span className="button"><button id="close_invoices" type="submit" onClick= {this.handleSubmit.bind(this)}>Close Invoices</button></span>) : ""}
             {this.state.status == "submitted" && this.state.can_reverse_invoices_privilege ? (<span className="button"><button id="revise_invoices" type="submit" onClick= {this.handleSubmit.bind(this)}>Reverse Invoices</button></span>) : ""}
          </span>) : ''}
        </div>
      </div>
    );
  }
}

class SelectionList extends React.Component {
  constructor(props) {
    super(props);
    this.state = {
      company_id: props.company_id,
      facilityItems: this.getFacilityBasedOnCompany(props.company_id) || [{ label: "Select All", value: "nil" }],
      CommonFacilityItems: this.props.company_id != "nil" ? this.props.common_sp_facility_list : [{ label: "Select All", value: "nil" }],
      numberCount: 0,
      numberError: '',
      isSubmitDisabled: false,
    };
  }

  getFacilityBasedOnCompany(company_id){
    const facilityItems = this.props.facility_list && this.props.facility_list[company_id]
      ? this.props.facility_list[company_id]
      : [{ label: "Select All", value: "nil" }];
      return facilityItems
  }

  handleChosen(event, fieldName) {
    let value;

    if (event.target) {
      value = event.target.value;
    } else {
      value = event.value;
    }
    this.setState({ [fieldName]: value });
    if(fieldName==='numbers'){
      this.updateNumberCount(value);
    }
    if(fieldName==='company_id'){
      const updatedFacilityList = this.getFacilityBasedOnCompany(value);
      this.setState(
        {
          'facilityItems':updatedFacilityList,
          'CommonFacilityItems': value != 'nil' ? this.props.common_sp_facility_list : [{ label: "Select All", value: "nil" }],
        });
    }
  }

  updateNumberCount(value) {
    const numbersArray = value.split(',').filter(num => num.trim() !== '');
    const count = numbersArray.length;
    let error = '';
    let isDisabled = false

    if (count > 50) {
      isDisabled = true
      error = 'Number count exceeded. Limit is 50.';
    }

    this.setState({ numberCount: count, numberError: error, isSubmitDisabled: isDisabled });
  }

  render() {
    return(
      <React.Fragment>
        <div>
          <span><h2 className="left"> Manage {this.props.type == 'customer' ? "Customer" : this.props.type == 'vendor' ? "Vendor" : "Internal"} Invoices </h2>
          <a href="#" style={{ color: '#B4593D'}} className="right" onClick={this.props.handleBack.bind(this)}>« Back</a> </span>

          <div>
            <form style={{ "width":"100%" }} onSubmit={this.props.handleFilterFormSubmit}>
              <div className="form-row mt-2">

                {this.props.type == 'internal' ? null : (
                  <React.Fragment>
                    <div className="col-md-3 mb-3">
                      <label htmlFor="customer_id">{this.props.type == 'customer' ? "Shipper" : "Vendor"}</label>
                      <Chosen id="company_id" name="company_id" defaultVal={this.props.company_id} type="customers" items={this.props.company_list} width="80%"  onChange={(value) => this.handleChosen(value, 'company_id')} />
                    </div>
                    {
                      this.props.type === 'customer' ? (
                        <React.Fragment>
                          <div className="col-md-3 mb-3">
                            <label htmlFor="common_sp_facility_id">Bill From Facility</label>
                            <Chosen id="common_sp_facility_id" name="common_sp_facility_id" type="facility" defaultVal={this.props.common_sp_facility_id} items={this.state.CommonFacilityItems} width="80%" onChange={(value) => this.handleChosen(value, 'common_sp_facility_id')} />
                          </div>
                          <div className="col-md-3 mb-3">
                            <label htmlFor="facility_id">Bill To Facility</label>
                            <Chosen id="facility_id" name="facility_id" type="facility" defaultVal={this.props.facility_id} items={this.state.facilityItems} width="80%" onChange={(value) => this.handleChosen(value, 'facility_id')} />
                          </div>
                        </React.Fragment>
                        ) : (
                        <React.Fragment>
                          <div className="col-md-3 mb-3">
                            <label htmlFor="facility_id">Bill From Facility</label>
                            <Chosen id="facility_id" name="facility_id" type="facility" defaultVal={this.props.facility_id} items={this.state.facilityItems} width="80%" onChange={(value) => this.handleChosen(value, 'facility_id')} />
                          </div>
                          <div className="col-md-3 mb-3">
                            <label htmlFor="common_sp_facility_id">Bill To Facility</label>
                            <Chosen id="common_sp_facility_id" name="common_sp_facility_id" type="facility" defaultVal={this.props.common_sp_facility_id} items={this.state.CommonFacilityItems} width="80%" onChange={(value) => this.handleChosen(value, 'common_sp_facility_id')} />
                          </div>
                        </React.Fragment>
                      )

                    }

                    <div className="col-md-3 mb-3" style={{"display":'none'}}>
                      <label htmlFor="invoice_group">Group</label>
                      <Chosen id="invoice_group" name="invoice_group" type="groups" items={this.props.groups} defaultVal={this.props.invoice_group} width="80%" onChange={(value) => this.handleChosen(value, 'invoice_group')} />
                    </div>
                  </React.Fragment>
                )}
              </div>
              <div className="form-row">
                <div className="col-md-3 mb-3">
                  <label htmlFor="status">Status</label>
                  <Chosen id="status" name="status" type="status" items={this.props.status_list} defaultVal={this.props.status} width="80%" onChange={(value) => this.handleChosen(value, 'status')}  />
                </div>

                <div className="col-md-3 mb-3">
                  <label htmlFor="from_date">From</label>
                  <DatePicker id="from_date" name="from_date" defaultVal={this.props.from_date} width="60%" onChange={(value) => this.handleChosen(value, 'from_date')} />
                </div>

                <div className="col-md-3 mb-3">
                  <label htmlFor="to_date">To</label>
                  <DatePicker id="to_date" name="to_date" defaultVal={this.props.to_date} width="60%" onChange={(value) => this.handleChosen(value, 'to_date')} />
                </div>

                <div className="col-md-3 mb-3">
                  <label htmlFor="numbers">Numbers</label>
                  <textarea type="text" className="form-control numbers-textarea-custom-height" id="numbers" name="numbers" placeholder="Numbers" onChange={(event) => this.handleChosen(event, 'numbers')} />
                  {this.state.numberError && <div className="text-danger">{this.state.numberError}</div>}
                </div>

              </div>
              <div className="form-row">
                <div className="col-md-3 mb-3 ml-auto">
                  <span className="button invoice-form-submit"><button type='submit' disabled={this.state.isSubmitDisabled}>Submit</button></span>
                </div>
              </div>
            </form>
          </div>

        </div>

{/*        <div> d-flex align-items-right justify-content-right mb-3 mt-3
         <span><h2 className="left"> Manage {this.props.type == 'customer' ? "Customer" : this.props.type == 'vendor' ? "Vendor" : "Internal"} Invoices </h2>
          <a href="#" style={{ color: '#B4593D'}} className="right" onClick={this.props.handleBack.bind(this)}>« Back</a> </span>
          <form className="full_width ">
            <table className="invisible_table" style={{"width": '100%'}}>
            <tbody>
            <tr>
             {this.props.type == 'internal' ? null : (
              <React.Fragment>
              <td><Chosen id="company_id" defaultVal={this.props.company_id} type="customers" items={this.props.company_list}
              label={<b style={{'whiteSpace': "pre"}}> {this.props.type == 'customer' ? "Shipper:" : "Vendor"} </b>} width="150px" onChange={this.props.handleGroupSelect.bind(this, 'company_id')}/></td>

               <td><Chosen id="facility_id" type="facility" items={facilityItems} label={<b>Facility: &nbsp;&nbsp; </b>} width="150px"
              onChange={this.props.handleGroupSelect.bind(this, 'facility_id')} /></td>
              </React.Fragment>
              )}
               <td><Chosen id="status" type="status" items={this.props.status_list} label={<b>Invoice Status: &nbsp;&nbsp; </b>} width="150px"
              onChange={this.props.handleGroupSelect.bind(this, 'status')} /></td>
            </tr>
            <tr><td>&nbsp;</td><td></td><td></td></tr>
            <tr>
            <td><Chosen id="group_id" type="groups" items={this.props.groups} label={<b>Invoice Group: &nbsp;&nbsp; </b>} width="150px" onChange={this.props.handleInvoiceGroupSelect.bind(this)}/></td>
              <td ><b>Invoice Date: </b>&nbsp;&nbsp;&nbsp;&nbsp;
               <DatePicker id="from_date" width="20%" defaultVal={this.props.from_date} onChange={this.props.handleGroupSelect.bind(this, 'from_date')}/>
              <DatePicker id="to_date" width="20%" onChange={this.props.handleGroupSelect.bind(this, 'to_date')} defaultVal={this.props.to_date} label={<b>&nbsp;To&nbsp; </b>}/></td>
            </tr>
            </tbody>
            </table><br/>
          </form>
        </div>*/}
      </React.Fragment>

    );
  }
}

class InvoiceHead extends React.Component {
  componentDidUpdate(prevProps) {
    if (prevProps.loading !== this.props.loading) {
      this.toggleSpinner(this.props.loading);
    }
  }

  toggleSpinner(loading) {
    if (!loading) {
      $(".blockUI").remove();
    }
  }

  render() {
    var columnsList=[
                      {key:'select_all', input_field: true, input_type: "checkbox", sortable: false, column_ref: "select_all", column_name: null ,className: null, sorting_type: "string", onClick: this.props.handleSelectAll(this)},
                      {key:'ref', input_field: false, input_type: null, sortable: true, column_ref: "ref", column_name: "ShipX Ref" ,className: null, sorting_type: "numeric"},
                      {key:'group', input_field: false, input_type: null, sortable: true, column_ref: "group", column_name: "Invoice Group/Facility" ,className: null, sorting_type: "string"},
                      {key:'vendor_invoice_number', input_field: false, input_type: null, sortable: true, column_ref: "vendor_invoice_number", column_name: "Vendor Invoice #" ,className: null, sorting_type: "string"},
                      {key:this.props.type == "internal" ? "internal " : "", input_field: false, input_type: null, sortable: this.props.type == "internal" ? true : false, column_ref: this.props.type == "internal" ? "internal" : "", column_name: this.props.type == "internal" ? "Customer Facility Name" : "" ,className: null, sorting_type: "string"},
                      {key:this.props.type == "internal" ? "internal " : "", input_field: false, input_type: null, sortable: this.props.type == "internal" ? true : false, column_ref: this.props.type == "internal" ? "internal" : "", column_name: this.props.type == "internal" ? "Vendor Facility Name" : "" ,className: null, sorting_type: "string"},
                      {key:this.props.type == "customer" ? "customer" : this.props.type == "vendor" ? "vendor" : null, input_field: false, input_type: null, sortable: this.props.type == "customer" ? true : this.props.type == "vendor" ? true : null, column_ref: this.props.type == "customer" ? "customer" : this.props.type == "vendor" ? "vendor" : null, column_name: this.props.type == "customer" ? "Customer" : this.props.type == "vendor" ? "Vendor" : null ,className: null, sorting_type: "string"},
                      {key:'invoice_value', input_field: false, input_type: null, sortable: true, column_ref: "invoice_value", column_name: "Invoice Value" ,className: null, sorting_type: "numeric"},
                      {key:'invoice_date', input_field: false, input_type: null, sortable: true, column_ref: "invoice_date", column_name: "Invoice Date" ,className: null, sorting_type: "date"},
                      {key:'payment_date', input_field: false, input_type: null, sortable: true, column_ref: "payment_date", column_name: "Payment Date" ,className: null, sorting_type: "date"},
                      {key:'status', input_field: false, input_type: null, sortable: false, column_ref: "status", column_name: "Status" ,className: null, sorting_type: "string"}
                    ]
      type = this.props.type
      handleCheckChieldElement = this.props.handleCheckChieldElement
       var product = this.props.loading ? (
        <React.Fragment>
          <tr id="spinnerRow">
            <td></td><td></td><td></td><td></td><td id="spinner">&nbsp;<Spinner animation="border" /></td><td></td><td></td><td></td><td></td>
          </tr>
        </React.Fragment>
        ) : ((this.props.invoice_list.length == 0) ? 
        (<tr><td colSpan='10'><center>No Data Found</center></td></tr>) : 
        this.props.invoice_list.map(function(product, index) {
          if (product.id.toString().indexOf("") === -1) {
            return;
          }
          return (<InvoiceTable product={product} key={product.id} type={type} handleCheckChieldElement={handleCheckChieldElement}/>)
        }))

      return (
      <div> 
        <SXSortedTable
          tableClassName = {this.props.className}
          updateDataOnSort = {(sortedData)=>this.props.updateDataOnSort(sortedData)}
          columns = {columnsList}
          handleOnClick={(e)=>this.props.handleSelectAll(this)}
          items = {this.props.invoice_list}
          body = {product}
          select_all_checkbox = {this.props.select_all_checkbox}
        />
        </div>
    );
  }
}

class InvoiceTable extends React.Component {
  render() {
    return (
      <tr>
        <td>
        { (this.props.product.status == "prepared" && this.props.product.can_submit == false) ?
        ( <i className="fa fa-exclamation tipsy_tag" title="Invoice date cannot be greater than current date." style={{"color": "orange"}}/>) :
          (this.props.product.status == "prepared" && this.props.product.revision_pending == true) ?
          ( <i className="fa fa-exclamation tipsy_tag" title="Revision Pending" alt="Invalid" style={{"color": "orange"}}/>) :
          (this.props.product.status == "prepared" && this.props.product.invalid_customer_gst == true) ?
          ( <i className="fa fa-exclamation tipsy_tag" title="Invalid Customer GST Number." alt="Invalid" style={{"color": "orange"}}/>) :
          (this.props.product.status == "prepared" && this.props.product.invalid_vendor_gst == true) ?
          ( <i className="fa fa-exclamation tipsy_tag" title="Invalid Vendor GST Number." alt="Invalid" style={{"color": "orange"}}/>) :
          (this.props.product.status == "prepared" && this.props.product.check_book_closure == false) ?
          ( <i className="fa fa-exclamation tipsy_tag" title={this.props.product.book_exception} alt="Invalid" style={{"color": "orange"}}/>) :
          (this.props.product.status == "prepared" && this.props.product.facility_in_hold == true) ?
          ( <i className="fa fa-exclamation tipsy_tag" title="Facility in hold." alt="Invalid" style={{"color": "orange"}}/>) :
          (this.props.product.status == "submitted" && this.props.product.can_email == false) ?
          ( <span><input type="checkbox" id={this.props.product} onClick={(e)=> this.props.handleCheckChieldElement(this.props.product)} 
            defaultChecked={this.props.product.is_checked}/> <i className="fa fa-exclamation tipsy_tag" title="Cannot be Mailed." alt="Invalid" style={{"color": "orange"}}/></span>) :
          (<input type="checkbox" id={this.props.product} onClick={(e)=> this.props.handleCheckChieldElement(this.props.product)} 
            defaultChecked={this.props.product.is_checked}/>)}
        </td>
        <td>
        <a href={window.location.href.replace("manage_invoices", this.props.product.id  )} data-popup="true" target="_blank">
          {this.props.product.ref}</a>&nbsp;
          <span>
            {this.props.product.status == "submitted" && this.props.product.pod_zip_exists ? (<i className="fa fa-file-archive tipsy_tag" alt="POD Zip" title="Pod Zip Attached" style={{"color": "blue"}}/>): null}
          </span>
        </td>
        <td>
         {this.props.product.group}
        </td>
        <td>
          {this.props.product.vendor_invoice_number}
        </td>
        {this.props.type == 'internal' ? (<td>
          {this.props.product.customer } : {this.props.product.customer_facility_name}
        </td>) : (<td></td>)} 

        {this.props.type == 'internal' ? (<td>
          {this.props.product.vendor } : {this.props.product.vendor_facility_name}
        </td>) : (<td></td>)} 

        {this.props.type == 'internal' ? (<td></td>) : (<td>
          {this.props.type == 'customer' ? this.props.product.customer : this.props.type == 'vendor' ? this.props.product.vendor : this.props.product.customer}
        </td>)}

        <td>
          {this.props.product.invoice_value}
        </td>
        <td>
          {this.props.product.invoice_date}
        </td>
        <td>
          {this.props.product.payment_date}
        </td>
        <td>
          {humanize(this.props.product.status)}
        </td>
      </tr>
    );
  }
}


function Showmail(props) {

   return (
    <React.Fragment>
      <Modal centered show={props.showAlert} onHide={props.handleDismiss} className="full_width ">
        <Modal.Header closeButton><Modal.Title>Send Mail To</Modal.Title></Modal.Header>
        <Modal.Body>
        <form id="email_invoices" onSubmit={props.handleSubmit} className="full_width" >
        <br/>
        <span> <b>Email Address: </b><br/></span><br/>
       
        
        <input
          className={"input " + (props.error && " has-error")}
          style={{width:'100%'}}
          defaultValue ={props.items}
          name = "items"
          placeholder="Type or paste comma seperated email addresses"
          onChange={props.handleChange.bind(this)}
          
        /><span> {"Enter comma seperated email ids"} </span>
        <br/><br/>
        <b>Include POD Zip : </b><span> &nbsp;
        <input type="checkbox" id="includePodZip" label = "Include POD Zip: "  
                           checked={props.includePodZip} onChange={(e)=> props.onChangeOfIncludePodZip(e)}/>
        </span>
        {props.error && <p className="error">{props.error}</p>}
            <span className="button"><button type="submit" disabled={props.items.length == 0}>Send</button></span>
        </form>

        </Modal.Body>
      </Modal>
    </React.Fragment>
  );
}

function ShowSubmit(props) {
  return (
    <React.Fragment>
      <Modal centered show={props.showAlert} onHide={props.handleDismiss} className="full_width ">
        <Modal.Header closeButton><Modal.Title>Submitted At:</Modal.Title></Modal.Header>
        <Modal.Body>

        <form id="submit_invoices" onSubmit={props.handleSubmit} className="full_width ">
         <br/>
          <span> 
          <input type="checkbox" id="updateInvoiceDateOnSubmitCheckBox" title = "Update Invoice Date"  
                           checked={props.updateInvoiceDateOnSubmit} onChange={(e)=> props.onChangeInvoiceDateOnSubmit(e)}/>
                           &nbsp; &nbsp;
          <b>Update Invoice Date</b>          
          <br/>
          {props.updateInvoiceDateOnSubmit ? <DatePicker title = "New Invoice Date" id="update_invoice_date_on_submit" width="50%"/> : null}
          </span> <br/><br/>
          <span><DatePicker id="submitted_at" endAt={new Date().toString()} width="50%" label={<b>Submitted At: <br/></b>} /></span><br/><br/>
          <span style={{width:"50%"}}><b>Notes: </b></span><span><textarea style={{width:'100%'}} type="text" id="notes"/></span><br/>
         <span className="button"><button type="submit">Submit</button></span>
        </form>

        </Modal.Body>
      </Modal>
    </React.Fragment>
  );
}
function ShowPrepare(props) {
  return (
    <React.Fragment>
      <Modal centered show={props.showAlert} onHide={props.handleDismiss} className="full_width ">
        <Modal.Header closeButton><Modal.Title>{props.title}</Modal.Title></Modal.Header>
        <Modal.Body>
        <form id="prepare_invoices" onSubmit={props.handleSubmit} className="full_width ">
          <br/>
          <span> 
          <input type="checkbox" id="updateInvoiceDateOnPrepareCheckBox" title = "Update Invoice Date"  
                           checked={props.updateInvoiceDateOnPrepare} onChange={(e)=> props.onChangeInvoiceDateOnPrepare(e)}/>
                           &nbsp; &nbsp;
          <b>Update Invoice Date</b>          
          <br/>
          {props.updateInvoiceDateOnPrepare ? <DatePicker title = "New Invoice Date" id="update_invoice_date_on_prepare" width="50%"/> : null}
          </span> <br/><br/>
          
          <span className="button"><button type="submit">Prepare</button></span>
        </form>
        </Modal.Body>
      </Modal>
    </React.Fragment>
  );
}
//The following methods are no longer required... Commenting them for future use
/*
handleChange(evt){
    this.setState({value: evt.target.value, error: null});    
  }
  handleKeyDown(evt){
    if (["Enter", "Tab", ","].includes(evt.key)) {
      evt.preventDefault();

      var value = this.state.value.trim();

      if (value && this.isValid(value)) {
        this.setState({
          items: [...this.state.items, this.state.value],
          value: ""
        });
      }
    }
  };

  handleDelete(item){
    this.setState({
      items: this.state.items.filter(i => i !== item)
    });
  };

  handlePaste(evt){
    evt.preventDefault();

    var paste = evt.clipboardData.getData("text");
    var emails = paste.match(/[\w\d\.-]+@[\w\d\.-]+\.[\w\d\.-]+/g);
    if (emails) {
      var toBeAdded = emails.filter(email => !this.isInList(email));
      this.setState({
        items: [...this.state.items, ...toBeAdded]
      });
    }
  };

  
*/
/*{props.items.map(item => (
           <span  key={item} style={{width: '90%'}} className="full_width small_border_form">{item}
            <button
              type="button"
              className="button float-right"
              onClick={() => props.handleDelete(item)}
            >
              &times;
            </button></span>
        ))}*/