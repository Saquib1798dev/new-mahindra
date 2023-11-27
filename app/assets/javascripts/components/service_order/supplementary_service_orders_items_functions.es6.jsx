function ServiceItemTable (props) {
  return (
    <React.Fragment>
    <SXTable striped hover>
        <ServiceItemListTableHeader tableVars = {props.tableVars} />
        <ServiceItemListTableRows errors={props.errors} disabled={props.disabled} onChange={(e, selectedRow, index)=>props.onChange(e, selectedRow, index)} 
          tableVars = {props.tableVars} items = {props.items} 
        />
      </SXTable>
      </React.Fragment>
  );

}
function ServiceItemListTableHeader (props)  {
  return (
    <thead>
      <tr>
        {props.tableVars.map((tableVar) => (<th key={tableVar.table_header} >{tableVar.table_header}</th>))}
      </tr>
    </thead>
  );
}

function ServiceItemListTableRows (props) {
  
  return <tbody>{props.items.map((listObj, index) => (<ServiceItemListTableRow errors={props.errors[index]} disabled={props.disabled} key={index} item={listObj.supplementary_service_order_line} tableVars = {props.tableVars} id ={index} onChange={(e)=>props.onChange(e, listObj, index)} />))}</tbody>;
}

function ServiceItemListTableRow (props)  {
  
  var Button = ReactBootstrap.Button;
  return (
    <tr>
      {props.tableVars.map(
        tableVar => (
          <td key={tableVar.table_header}>
            {
              tableVar.input == true ? (
                <SXFieldGroup id={props.id} errors={props.errors} disabled={props.disabled} defaultValue={props.item[tableVar.api_field]} name={tableVar.api_field} type="text"  onChange = {(e) => props.onChange(e)} />
              
            ) : (props.item[tableVar.api_field])
            
            
          }
          </td>
        )
      )}
    </tr>
  );
  return null;
}