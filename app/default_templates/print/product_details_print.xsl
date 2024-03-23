<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
   <xsl:output method="html"/>
   <xsl:key name="lrKey" match="lrs/lr" use="number"/>

  <xsl:template match="manifest">
    <!-- Loop through unique lr numbers -->
    <xsl:for-each select="lrs/lr[generate-id() = generate-id(key('lrKey', number)[1])]">
      <!-- Apply templates for each lr number -->
      <xsl:apply-templates mode="consignment" select="key('lrKey', number)"/>
      <!-- <xsl:apply-templates mode="consignment" select="."/> -->
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="lrs/lr" mode="consignment" >
  <!-- <xsl:template match="*" mode="consignment" > -->
    <div style="page-break-before: always;">
      <table class="visible_table">
        <tr>
          <td style="width:20px;">
           <img style="width:90px; height:52px;">
              <xsl:attribute name="src">
                 <xsl:value-of select='logo-small'/>
              </xsl:attribute>
            </img>
          </td>
          <td style="width:245px;">
                  <!-- <strong><xsl:value-of select='lrs/lr/original-shipper-name'/></strong> -->
             <strong><xsl:value-of select='original-shipper-name'/></strong>
          </td>
          <td style="width:158px;">
            <strong>Receiving Plant/SY</strong>
          </td>
          <td>
            <!-- <strong><xsl:value-of select='lrs/lr/consignee-city'/></strong> -->
            <strong><xsl:value-of select='consignee-city'/></strong>
          </td>
        </tr>
      </table>
      <table class="visible_table">
        <tr>
          <td style="width:347px; border-bottom: solid 1.5px #fff; border-top: solid 1.5px #fff">
            <strong>STOCKYARD INSPECTION REPORT(SYIR)</strong>
          </td>
          <td style="width:158px; border-bottom: solid 1.5px #fff; border-top: solid 1.5px #fff">
            <strong>Received From Plant/SY</strong><br/>
          </td>
          <td style="border-bottom: solid 1.5px #fff; border-top: solid 1.5px #fff">
            <!-- <strong><xsl:value-of select='lrs/lr/consignor-city'/></strong> -->
            <strong><xsl:value-of select='consignor-city'/></strong>
          </td>
        </tr>
      </table>
      <table class="visible_table">
        <tr style="font-size: 8pt">
          <td style="width:140px;">Inspection Report No.:</td>
          <td style="width:195px;">
<!--             SYIR/<xsl:if test="lrs/lr/consignee-facility-code != ''"><xsl:value-of select='lrs/lr/consignee-facility-code'/>/</xsl:if>
            <xsl:if test="lrs/lr/delivery-date-format != ''"><xsl:value-of select='lrs/lr/delivery-date-format'/>/</xsl:if><xsl:value-of select='lrs/lr/number'/> -->
            SYIR/<xsl:if test="consignee-facility-code != ''"><xsl:value-of select='consignee-facility-code'/>/</xsl:if>
            <xsl:if test="delivery-date-format != ''"><xsl:value-of select='delivery-date-format'/>/</xsl:if><xsl:value-of select='number'/>
          </td>
          <td style="width:158px;">Inspection Date:</td>
          <!-- <td><xsl:value-of select='lrs/lr/delivery-date'/></td> -->
          <td><xsl:value-of select='delivery-date'/></td>
        </tr>
      </table>
      <table class="visible_table">
        <tr><td style="border-bottom: solid 1.5px #fff; border-top: solid 1.5px #fff"><center><strong>Transporter Details</strong></center></td></tr>
      </table>

      <table class="visible_table" style="font-size: 8pt">
        <tr>
          <td style="width:105px;"><strong>BA Code:</strong></td>
          <td style="width:200px;">
            <xsl:value-of select="secondary-service-provider-code"/>
            <!-- <xsl:value-of select="ftl-secondary-service-provider-code"/> -->
          </td>
          <td style="width:118px;"><strong>Trailer Number:</strong></td>
          <td>
            <xsl:value-of select="vehicle-number"/>
            <!-- <xsl:value-of select="vehicle-number-product-details-print"/> -->
          </td>
        </tr>
        <tr>
          <td><strong>Reporting Date:</strong></td>
          <td><xsl:value-of select='reached-dest-date'/></td>
          <td><strong>Unloading Date:</strong></td>
          <!-- <td><xsl:value-of select='lrs/lr/delivery-date'/></td> -->
          <td><xsl:value-of select='delivery-date'/></td>
        </tr>
        <tr>
          <td><strong>Reporting Time:</strong></td>
          <!-- <td><xsl:value-of select='lrs/lr/reached-dest-time'/></td> -->
          <td><xsl:value-of select='reached-dest-time'/></td>
          <td><strong>Unloading Time:</strong></td>
          <td><xsl:value-of select='delivery-time'/></td>
        </tr>
        <tr>
          <td><strong>Lr No:</strong></td>
          <!-- <td><xsl:value-of select="lrs/lr/number"/></td> -->
          <td><xsl:value-of select="number"/></td>
          <td><strong>Trailer Capacity:</strong></td>
          <td>
            <xsl:choose>
              <xsl:when test="substring(truck-category-name, 3, 1) = 's' or substring(truck-category-name, 3, 1) = 'S'">
                <xsl:value-of select="substring(truck-category-name, string-length(truck-category-name))"/>
              </xsl:when>
              <xsl:otherwise>
                <xsl:value-of select="substring(truck-category-name, string-length(truck-category-name) - 1)"/>
              </xsl:otherwise>
            </xsl:choose>
          </td>
        </tr>
      </table>
      <table class="visible_table">
        <tr><td style="border-bottom: solid 1.5px #fff; border-top: solid 1.5px #fff"><center><strong>Tractor Details</strong></center></td></tr>
      </table>

      <table class="visible_table" style="font-size: 9pt">
        <tr>
          <td style="width:36px;"><strong>Sr No.</strong></td>
          <td style="width:90px;"><strong>Tractor DC</strong></td>
          <td style="width:90px;"><strong>Tractor Serial No.</strong></td>
          <td style="width:69px;"><strong>DC Date</strong></td>
          <td style="width:44px;"><strong>Status</strong></td>
          <td style="width:99px;"><strong>Remark</strong></td>
        </tr>
        <!--<xsl:for-each select="lrs/lr">-->
          <xsl:for-each select="lr-contents/lr-content">
            <tr>
              <td><xsl:value-of select="position()" /></td>
              <td><xsl:value-of select='invoice-number'/>/<xsl:value-of select='delivery-order-number'/></td>
              <td><xsl:value-of select='inventory-reference'/></td>
              <td><xsl:value-of select='invoice-date'/></td>
              <xsl:choose>
                <xsl:when test= "S-Y-I-R-Remark != ''">
                  <td>NOT OK</td>
                </xsl:when>
                <xsl:otherwise>
                  <td>OK</td>
                </xsl:otherwise>
              </xsl:choose>
              <td style="line-height:12px;"><xsl:value-of select='S-Y-I-R-Remark'/></td>
            </tr>
          </xsl:for-each>
          </table>
        </xsl:for-each>
      <table class="visible_table">
          <tr>
            <td style="border-top: solid 2.2px #fff"><strong>Tool Kit Qty-</strong></td>
            <!-- <td style="border-top: solid 2.2px #fff"><strong><xsl:value-of select='lrs/lr/products-count'/></strong></td> -->
            <td style="border-top: solid 2.2px #fff"><strong><xsl:value-of select='products-count'/></strong></td>
            <td style="border-top: solid 2.2px #fff"><strong>Starting Key Qty-</strong></td>
            <!-- <td style="border-top: solid 2.2px #fff"><strong><xsl:value-of select='lrs/lr/products-count'/></strong></td> -->
            <td style="border-top: solid 2.2px #fff"><strong><xsl:value-of select='products-count'/></strong></td>
            <td style="border-top: solid 2.2px #fff"><strong>Fuel Tank Key Qty-</strong></td>
            <!-- <td style="border-top: solid 2.2px #fff"><strong><xsl:value-of select='lrs/lr/products-count'/></strong></td> -->
            <td style="border-top: solid 2.2px #fff"><strong><xsl:value-of select='products-count'/></strong></td>
          </tr>
        </table>
        <table class="visible_table">
          <tr>
            <td style="width:328px; line-height:20px; text-align: center; border-top: solid 2.2px #fff"><br/><br/><br/><strong>Driver Name <xsl:text><![CDATA[&]]></xsl:text> Signature</strong></td>
            <td style="text-align: center; line-height:17px; border-top: solid 2.2px #fff"><br/><br/><br/><strong>Stockyard Incharge Name <xsl:text><![CDATA[&]]></xsl:text> Signature<br/>
                                                            <!-- For: M <xsl:text><![CDATA[&]]></xsl:text> M Ltd., <xsl:value-of select='lrs/lr/consignee-city'/> Stockyard</strong></td> -->
                                                            For: M <xsl:text><![CDATA[&]]></xsl:text> M Ltd., <xsl:value-of select='consignee-city'/> Stockyard</strong></td>
          </tr>
        </table>
        <table class="visible_table">
          <tr>
            <td style="width:328px; border-top: solid 2.2px #fff"><strong>Format No.
            &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
             230F7</strong></td>
            <td style="border-top: solid 2.2px #fff"><strong>Rev.</strong></td>
          </tr>
        </table>
        <table class="visible_table">
          <tr>
            <td style="width:328px; border-top: solid 2.2px #fff"><strong>Date
            &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; : &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
             15-10-2009</strong></td>
            <td style="border-top: solid 2.2px #fff"><strong></strong></td>
          </tr>
           <tr>
            <td style="width:328px; border-top: solid 2.2px #fff"><strong>Approver
            &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; : &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
            </strong></td>
            <td style="border-top: solid 2.2px #fff"><strong></strong></td>
          </tr>
           <tr>
            <td style="width:328px; border-top: solid 2.2px #fff"><strong>Refer Sop No.
            &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
            SCPC/OBL/20</strong></td>
            <td style="border-top: solid 2.2px #fff"><strong></strong></td>
          </tr>
        </table>

      <style type="text/css">
          table.visible_table tr td {

          border-left: solid 2.2px #000;
          border-right: solid 2.2px #000;
          border-top: solid 2.2px #000;
          border-bottom: solid 2.2px #000;
          line-height: 7px;
         }
         body {margin-inline-start: 26px;}
      </sytle>
      <style type="text/css">
        table.visible_table tr td {
        border-left: solid 1.5px #000;
        border-right: solid 1.5px #000;
        border-top: solid 1.5px #000;
        border-bottom: solid 1.5px #000;
         line-height: 7px;
       }
      </sytle>
    </div>
</xsl:template>
