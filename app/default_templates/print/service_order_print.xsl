<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="supplementary-service-order">
  <xsl:if test="number != ''">
    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Service Order Copy'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
    <xsl:apply-templates mode="dotted_line" select="."/>
  </xsl:if>
 
</xsl:template>

<xsl:template match="*" mode="copy_type">
  <xsl:param name="copy_type"/>
  <table class="visible_table">
    <tr>
      <td style="text-align: center; width: 70px;"><strong><xsl:value-of select="$copy_type"/></strong></td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="barcode_block">
  <table class="visible_table" style="height:35px">
    <tr>
      <td style="vertical-align: middle; border-color: BLACK">
        <center>
          <img style="width:320px; height:25px;">
            <xsl:attribute name="src">
              <xsl:value-of select='barcode-url'/>
            </xsl:attribute>
          </img>
        </center>
      </td>
      <td style="width: 22%; vertical-align: middle">
        <p style="font-size: 7.5pt"><center><b>*PLEASE DO NOT SIGN OR STAMP ON THE BARCODE*</b></center></p>
      </td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="dotted_line">
  <br/>
  <hr style="border-top: dotted 1px;"/>
  <br/>
</xsl:template>

<xsl:template match="*" mode="details">
  <table class="visible_table">
    <tr>
      <td colspan="2">
        <center>
          <img src = "{logo-small}"></img>
        </center>
      </td>
      <td colspan="5">
        <strong><xsl:value-of select='shipx-customer-name'/></strong><br/>
         <xsl:value-of select="shipx-customer-address-text"/><br/>
         <xsl:if test="vendor-bill-number != ''">
            <strong>PAN No.:</strong>
            <xsl:value-of select='pan-number'/>&#160;&#160;&#160;
            <strong>Service Tax No.:</strong>
            <xsl:value-of select="st-number"/>&#160;&#160;&#160;
            <strong>CIN No.:</strong>
            <xsl:value-of select="cst-number"/>
         </xsl:if>
      </td>
    </tr>
    <tr>
      <td style="width: 15%; border-right: none; border-bottom:none; border-left:none;">
        <strong>Service Provided:</strong><br/>
        <xsl:if test="provided-for-summary !=''">
          <strong>Provided For:</strong>
        </xsl:if>
      </td>
      <td style="border-right: none; border-bottom:none; border-left:none; width: 9%;">
        <b><xsl:value-of select="provided-service-option-name"/></b><br/>
        <b><xsl:value-of select="provided-for-summary"/></b>
      </td>
      <td style="border-right: none; border-bottom:none; border-left:none; padding:0 0 0 35px;"></td>
      <td colspan="1" style="width: 50%;">
        <strong><center>
        <u>SERVICE ORDER NOTE - Non Negotiable</u><br/>
        AT OWNER'S RISK
      </center></strong>
      </td>
      <td style="border-right: none; border-bottom:none; border-left:none; padding:0 15px;"></td>
      <td style="width: 25px;  border-right: none;">
       <strong>S.O.No:</strong><br/>
       <strong>Status:</strong><br/>
       <strong>Requested Date:</strong><br/>
       
      </td>
      <td  colspan="2" style=" border-left: none; "><center>
        <xsl:value-of select="number"/><br/>
        <xsl:value-of select="status"/><br/>
        <xsl:value-of select="requested-date"/><br/>
        </center>
      </td>
    </tr>
  </table><br/>
  <table class="invisible_table">
    <tr>
      <td>
        <strong>Customer: </strong>
      </td>
      <td style="width: 35%;">
        <xsl:value-of select="customer-name" />
      </td>
      <td></td>
      <td >
        <strong>Vendor:</strong>
      </td>
      <td style="width: 40%;">
        <xsl:value-of select="service-provider-name" />
      </td>
    </tr>
    <tr>
      <td>
        <strong>Customer Reference:</strong>
      </td>
      <td style="width: 35%;">
        <xsl:value-of select="customer-reference" />
      </td>
      <td></td>
      <td>
        <strong>Vendor Reference:</strong>
      </td>
      <td style="width: 40%;"> 
        <xsl:value-of select="vendor-reference" />
      </td>
    </tr>
    <tr>
      <td>
        <strong>Address: </strong>
      </td>
      <td style="height: 30px">
        <xsl:value-of select="customer-address"/> 
      </td>
      <td></td>
      <td>
        <strong>Address:</strong>
      </td>
      <td style="height: 30px">
        <xsl:value-of select="service-provider-address-text"/>
      </td>
    </tr>
    
    <br/>
    <tr> 
      <td style="width: 5%;">
        <b>Facility: </b><br/>
        <b>Address: </b>
      </td>
      <td style="width: 25%;">
         <xsl:value-of select="executed-facility-company-name"/> -  
         <xsl:value-of select="executed-facility-name"/> (<xsl:value-of select="executed-facility-code"/>)<br/>
         <xsl:value-of select="executed-facility-address"/>
      </td>
      <td></td>
      <xsl:if test="facility-id != executed-facility-id">
        <td >
        <b>Managed by Facility: </b><br/>
        <b>Address: </b>
      </td>
      <td style="width: 50%;">
         <xsl:value-of select="facility-company-name"/> -  
         <xsl:value-of select="facility-name"/> (<xsl:value-of select="facility-code"/>)
         <br/>
         <xsl:value-of select="facility-address"/>
      </td>
      </xsl:if>
      
    </tr> <br/>
    <tr>
      <td style="width: 20%">
        <strong>Start Date: </strong><br/>
      </td>
      <td style="width: 5%;">
        <xsl:value-of select="start-date" /><br/>
      </td>
      <td></td>
      <td style="width: 25%">
        <strong>Completed Date:</strong><br/>
      </td>
      <td style="width: 5%;">
        <xsl:value-of select="actual-completion-date" /><br/>
      </td>
      <td></td>
    </tr>
    <tr>
      <xsl:if test="service-category-name != 'Transportation Supplementary'">
        <td>
          <strong>Effective Start Date: </strong><br/>
        </td>
        <td style="width:10%;">
          <xsl:value-of select="applicable-start-date" /><br/>
        </td>
        <td></td>
        <td>
          <strong>Effective End Date: </strong><br/>
        </td>
        <td style="width:10%;">
          <xsl:value-of select="applicable-end-date" /><br/>
        </td>
        <td></td>
      </xsl:if>
    </tr><br/>
    <tr>
      <td style="width: 10%;">
        <xsl:choose>
          <xsl:when test="service-label-for-ref-1 !=''" > 
            <strong><xsl:value-of select="service-label-for-ref-1" />:</strong><br/>
          </xsl:when>
           <xsl:otherwise>
            <strong>Ref #1:</strong><br/>
          </xsl:otherwise>
         </xsl:choose>
      </td>
      <td style="width: 5%;">
        <xsl:value-of select="ref-1" /><br/>
      </td>
      <td></td>
       <td style="width: 10%;">
        <xsl:choose>
          <xsl:when test="service-label-for-ref-2 !=''" > 
            <strong><xsl:value-of select="service-label-for-ref-2" />:</strong><br/>
          </xsl:when>
           <xsl:otherwise>
            <strong>Ref #2:</strong><br/>
          </xsl:otherwise>
         </xsl:choose>
      </td>
      <td style="width: 5%;">
        <xsl:value-of select="ref-2" /><br/>
      </td>
      <td></td>
       
    </tr><br/>
    <tr>
    <td style="width: 10%;">
        <xsl:choose>
          <xsl:when test="service-label-for-ref-3 !=''" > 
            <strong><xsl:value-of select="service-label-for-ref-3" />:</strong><br/>
          </xsl:when>
           <xsl:otherwise>
            <strong>Ref #3:</strong><br/>
          </xsl:otherwise>
         </xsl:choose>
      </td>
      <td style="width: 5%;">
        <xsl:value-of select="ref-3" /><br/>
      </td>
      <td></td>
      <xsl:if test="service-label-for-ref-4 !=''" >
        <td style="width: 10%">
          <strong><xsl:value-of select="service-label-for-ref-4" />:</strong><br/>
        </td>
        <td style="width: 5%;">
          <xsl:value-of select="ref-4" /><br/>
        </td>
        <td></td>
      </xsl:if>
    </tr>
    <tr>
      <xsl:if test="service-label-for-ref-5 !=''" >
        <td style="width: 10%">
          <strong><xsl:value-of select="service-label-for-ref-5" />:</strong><br/>
        </td>
        <td style="width: 5%;">
          <xsl:value-of select="ref-5" /><br/>
        </td>
        <td></td>
      </xsl:if>
    </tr>

  </table>
  <xsl:if test="items-size &gt; 0">
    Received the service on terms and conditions printed on our website:
    <table class="visible_table">
      <tr>
        <td style="width: 30%"><strong>Service Item</strong></td>
        <td style="width: 30%"><strong>Unit Type</strong></td>
        <td style="width: 8%"><strong>Units</strong></td>
        <td style="width : 8%"><strong>Units Completed</strong></td>
      </tr>
      <xsl:for-each select="supplementary-service-order-lines/supplementary-service-order-line">
        <tr style="height: 20px;">
            <td><xsl:value-of select='service-item/display-name'/></td>
            <td>
              <xsl:value-of select="unit-type"/>
            </td>
            <td style="font-size: 7.5pt;"><xsl:value-of select="units"/></td>
            <td style="font-size: 7.5pt;"><xsl:value-of select="units-completed"/></td>
        </tr>
      </xsl:for-each>
    </table>
  </xsl:if>
  <div class="primary">
    <xsl:choose>
      <xsl:when test="customer-bill-number !=''">
        <h4>Customer Bill </h4>
          <table class="invisible_table">
            <tr>
              <td><b>Number</b></td>
              <td><xsl:value-of select="customer-bill-number"/></td>
            </tr>
            <tr>
              <td><b>Payment Mode</b></td>
              <td><xsl:value-of select="customer-bill-payment-status"/></td>
            </tr>
            <xsl:if test="customer-supplementary-service-order-bill/invoice-id!=''">
              <tr>
                <td><b>Invoice No</b></td>
                <td><xsl:value-of select="customer-supplementary-service-order-bill/invoice-id"/></td>
              </tr>
              <tr>
                <td><b>Invoice Status</b></td>
                <td><xsl:value-of select="customer-bill-invoice-status"/></td>
              </tr>
            </xsl:if>
          </table>
          <table class="visible_table">
            <tr>
              <td style="width: 30%"><strong>Charge Type</strong></td>
              <td style="width: 15%"><strong>Actual Units</strong></td>
              <td style="width: 8%"><strong>Unit Charge</strong></td>
              <td style="width :23%"><strong>Unit Measure</strong></td>
              <td style="width: 8%"><strong>Fixed Charges</strong></td>
              <td style="width : 8%"><strong>Total</strong></td>

            </tr>
            <xsl:for-each select="customer-bill-charge-line-items/charge-line-item">
              <tr style="height: 10px;">
                <xsl:choose>
                  <xsl:when test="is-penalty ='true'" > 
                    <td style="color : red;"><b><xsl:value-of select="display-description" /></b></td>
                  </xsl:when>
                   <xsl:otherwise>
                    <td><b><xsl:value-of select='display-description'/></b></td>
                  </xsl:otherwise>
                </xsl:choose>
                <td>
                    <xsl:value-of select="units"/>
                </td>
                <td style="font-size: 7.5pt;"><xsl:value-of select="unit-charge"/></td>
                <td style="font-size: 7.5pt;"><xsl:value-of select="unit-measure"/></td>
                <td style="font-size: 7.5pt;"><xsl:value-of select="fixed-charge"/></td>
                <xsl:choose>
                  <xsl:when test="is-minimum-charge ='true'" > 
                    <td style="font-size: 7.5pt;"><xsl:value-of select="total-charge"/><b style="color:blue;">*</b></td>
                  </xsl:when>
                   <xsl:otherwise>
                    <td style="font-size: 7.5pt;"><xsl:value-of select="total-charge"/></td>
                  </xsl:otherwise>
                </xsl:choose>
              </tr>
            </xsl:for-each>
            <tr>
              <td><b>Total</b></td>
              <td></td>
              <td></td>
              <td></td>
              <td></td>
              <td style="font-size: 7.5pt;"><xsl:value-of select="customer-supplementary-service-order-bill/total-charge"/></td>
            </tr>
          </table>
      </xsl:when>
      <xsl:otherwise>
        <h4>Customer Bill </h4>
        <b style="font-size: 7.0pt;">Not Available </b>
      </xsl:otherwise>
    </xsl:choose>
  </div>
  <div class="secondary">
    <xsl:choose>
      <xsl:when test="vendor-bill-number !=''">
        <h4>Vendor Bill </h4>
          <table class="invisible_table">
            <tr>
              <td><b>Number</b></td>
              <td><xsl:value-of select="vendor-bill-number"/></td>
            </tr>
            <tr>
              <td><b>Payment Mode</b></td>
              <td><xsl:value-of select="vendor-bill-payment-status"/></td>
            </tr>
            <xsl:if test="vendor-supplementary-service-order-bill/invoice-id!=''">
              <tr>
                <td><b>Invoice No</b></td>
                <td><xsl:value-of select="vendor-supplementary-service-order-bill/invoice-id"/></td>
              </tr>
              <tr>
                <td><b>Invoice Status</b></td>
                <td><xsl:value-of select="vendor-bill-invoice-status"/></td>
              </tr>
            </xsl:if>
          </table>
          <table class="visible_table">
            <tr>
              <td style="width: 30%"><strong>Charge Type</strong></td>
              <td style="width: 15%"><strong>Actual Units</strong></td>
              <td style="width: 8%"><strong>Unit Charge</strong></td>
              <td style="width :23%"><strong>Unit Measure</strong></td>
              <td style="width: 8%"><strong>Fixed Charges</strong></td>
              <td style="width :8%"><strong>Total</strong></td>

            </tr> 
            <xsl:for-each select="vendor-bill-charge-line-items/charge-line-item">
              <tr style="height: 10px;">
                <xsl:choose>
                  <xsl:when test="is-penalty ='true'" > 
                    <td style="color:red;"><b><xsl:value-of select="display-description" /></b></td>
                  </xsl:when>
                   <xsl:otherwise>
                    <td><b><xsl:value-of select='display-description'/></b></td>
                  </xsl:otherwise>
                </xsl:choose>
                <td>
                    <xsl:value-of select="units"/>
                </td>
                <td style="font-size: 7.5pt;"><xsl:value-of select="unit-charge"/></td>
                <td style="font-size: 7.5pt;"><xsl:value-of select="unit-measure"/></td>
                <td style="font-size: 7.5pt;"><xsl:value-of select="fixed-charge"/></td>
                <xsl:choose>
                  <xsl:when test="is-minimum-charge ='true'" > 
                    <td style="font-size: 7.5pt;"><xsl:value-of select="total-charge"/><b style="color:blue;">*</b></td>
                  </xsl:when>
                   <xsl:otherwise>
                    <td style="font-size: 7.5pt;"><xsl:value-of select="total-charge"/></td>
                  </xsl:otherwise>
                </xsl:choose>
              </tr>
            </xsl:for-each>
            
            <tr>
              <td><b>Total</b></td>
              <td></td>
              <td></td>
              <td></td>
              <td></td>
              <td style="font-size: 7.5pt;"><xsl:value-of select="vendor-supplementary-service-order-bill/total-charge"/></td>
            </tr>
          </table>
      </xsl:when>
      <xsl:otherwise>
        <h4>Vendor Bill </h4>
        <b style="font-size: 7.0pt;">Not Available </b>
      </xsl:otherwise>
    </xsl:choose>
  </div>
 
  <xsl:apply-templates mode="barcode_block" select="."/>
    <div class= "primary" style="padding:5px 7px;">
    <p style="font-size: 4.8pt;">
      I/We do hereby certify that the above particulars of the service order requested by me/us have been correctly entered into and the service order is booked with full knowledge of the terms and conditions of this S.O.Note, which I/We accept.
    </p><br/>
    ______________________________________________<br/>
    Signature of Customer, his Agent or Representative<br/><br/>
    ______________________________________________<br/>
    Signature of Incharge for <xsl:value-of select='service-provider-name'/>
    </div>
    <div class= "secondary" style="padding:5px;">
      <strong>Delivery Instruction :</strong><br/>
    <p style="font-size: 4.8pt;">
      Any Octroi, sales tax, entry tax duties or taxes as may be applicable on the
      service will be paid by customer at the time of delivery of service.
    </p>
    <table class="visible_table">
    <tr>
      <td colspan="4" style="text-align: center;">
        Proof of delivery
      </td>
    </tr>
    <tr>
      <td>Date.:</td>
      <td style="width: 50%;"></td>
      <td>Time.:</td>
      <td style="width: 40%;"></td>
    </tr>
    <tr style="height: 30px;">
      <td colspan="2">Received by (Name & Sign):</td>
      <td colspan="2">Remarks:</td>
    </tr>
    </table>
    </div>
    <div class="clear"></div>
    <p style="font-size: 4pt;">
    The Terms and Conditions of this G.C.Note are mentioned on <a href="http://www.shipx.in"><span style="color:blue"><u> http://www.shipx.in </u></span></a> ["T&#38;Cs"]. If you are unable to see the T&#38;Cs you may contact on<span style="color:red"> 080-40966027</span>   .   All disputes are subject to Mumbai jurisdiction only
    </p>
    <div class="clear"></div>


  <style type="text/css">
    body {
        font-size:6pt;
         }
    td, th {
        padding: 0px 0px;
        }
  </style>

</xsl:template>

</xsl:stylesheet>