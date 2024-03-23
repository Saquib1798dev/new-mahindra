<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>
  <xsl:key name="k" match="consignee-city" use="."/>
  
  <xsl:template match="manifest">
    <xsl:for-each select="sub-manifests/sub-manifest">
      <xsl:apply-templates mode="sub-manifest" select="."/>
      <xsl:apply-templates mode="lr-heading" select="."/>
      <xsl:for-each select="lr">
        <xsl:apply-templates mode="lr" select=".">
          <xsl:with-param name="pos" select="position()"/>
        </xsl:apply-templates>
      </xsl:for-each>
      <br />
      <xsl:apply-templates mode="lr-heading-summary" select="."/>
      <xsl:apply-templates mode="lr-summary" select="lr[generate-id() = generate-id(key('groups', consignee-facility-name)[1])]">
        <xsl:with-param name="pos" select="position()"/>
      </xsl:apply-templates>

      <p style="page-break-before: always"/>

      <xsl:apply-templates mode="lr-summary-sub" select="lr[generate-id() = generate-id(key('groups', consignee-facility-name)[1])]">
        <xsl:with-param name="pos" select="position()"/>
      </xsl:apply-templates>
      
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*" mode="consignee">
    <xsl:apply-templates select="consignee-city[generate-id() = generate-id(key('k', .))]"/>
  </xsl:template>

  <xsl:template match="consignee-city">
    <xsl:value-of select="count(key('k', .))"/>
  </xsl:template>

  <xsl:template match="file_item_nbr">
    <file_item_nbr>
      <xsl:number level="any"/>
    </file_item_nbr>
  </xsl:template>

    
  <xsl:template match="*" mode="sub-manifest">
    <xsl:param name="cityname"/>
    
    <table>
      <tr>
        <td colspan="3">
          <b>CROSSDOCK</b>
        </td>
        <td style="text-align: right;">
          <xsl:if test="true">
            REPRINT
          </xsl:if>
        </td>
        <td>
          <b>Date : </b>
        </td>
        <td style="text-align: right; width:22%;">
          <xsl:value-of select='../../date'/>
        </td>
      </tr>
      <tr>
        <td>
          <b>Manifest :</b>
        </td>
        <td colspan="3">
          <xsl:value-of select='display-number'/>
          <xsl:if test= "$cityname != ''">-
            <xsl:value-of select="$cityname"/>
          </xsl:if>
          : <xsl:value-of select='../../lane'/>
        </td>
        <td style="width:15%;">
          <b>Manifest Date:</b>
        </td>
        <td style="text-align: right; width:19.5%;">
          <xsl:value-of select='../../manifest-date'/>
        </td>
      </tr>
      <tr>
        <td style="width:12%;">
          <b>Vehicle# : </b>
        </td>
        <td>
          <xsl:value-of select='../../pickup-vehicle-number'/>
        </td>
        <td>
          <b>Status :</b>
        </td>
        <td>
          <xsl:value-of select='../../dispatch-event-status'/>
        </td>
        <td colspan="2" rowspan="3" style="vertical-align: middle; border-left: 1px solid #CCC;">
          <strong>
            <center>
              <img height="20" width="200">
                <xsl:attribute name="src">
                  <xsl:value-of select='../../barcode-url'/>
                </xsl:attribute>
              </img><br/>
              Trip Sheet # <xsl:value-of select='../../number'/>
            </center>
          </strong>
        </td>
      </tr>
      <tr>
        <td>
          <b>Origin :</b>
        </td>
        <td colspan="3">
          <xsl:value-of select='origin-code'/>, <xsl:value-of select='origin'/>
        </td>
      </tr>
      <tr>
        <td>
          <b>Destination:</b>
        </td>
        <td colspan="3">
          <xsl:value-of select='destination-code'/>, <xsl:value-of select='destination'/>
        </td>
      </tr>
    </table>
    <table>
      <tr>
        <td>
          <b>Total# of Consignments :</b>
        </td>
        <td style="text-align: center;">
          <xsl:value-of select='lr-count'/>
        </td>
        <td>
          <b>Total Packages: </b>
        </td>
        <td style="text-align: center;">
          <xsl:value-of select='lrs-total-items'/>
        </td>
        <td>
          <b>BA: </b>
        </td>
        <td style="text-align: center; width:200px;">
          <xsl:value-of select='../../secondary-service-provider-name'/>
        </td>
      </tr>
      <tr>
        <td>
          <b>Total Volumetric Weight :</b>
        </td>
        <td style="text-align: center;">
          <xsl:value-of select='lrs-total-volumetric-weight'/>   Tonnes
        </td>
        <td>
          <b>Total weight: </b>
        </td>
        <td style="text-align: center;">
          <xsl:value-of select='lrs-total-weight'/>   Tonnes
        </td>
        <td></td>
        <td></td>
      </tr>
    </table>

    <style>
      table {
      width: 110%;
      margin: 0 0;
      border-collapse: collapse;
      border:1px solid #CCC;
      }
      tr {
      border:none;
      }
    </style>

  </xsl:template>

  <xsl:template match="*" mode="lr-heading">
    <table>
      <tr style="font-weight: bold; font-size:9pt;">
        <td style="width:60px;">LR#</td>
        <td style="width:45px;">Invoice #</td>
        <td style="width:40px;">REF1</td>
        <td style="width:70px;">Consignor</td>
        <td style="width:70px;">LR Origin</td>
        <td style="width:70px;">Consignee</td>
        <td style="width:70px;">LR Destination</td>
        <td style="width:50px;">Weight (kgs)</td>
        <td style="width:50px;">Vol Weight (kgs)</td>
        <td style="width:30px;"># Pkgs</td>
        <td style="width:50px;">Billable Weight (kgs)</td>
      </tr>
    </table>
  </xsl:template>

  <xsl:template match="*" mode="lr-heading-summary">
    <table>
      <tr style="font-weight: bold; font-size:9pt;">
        <td style="width:70px;">Consignee</td>
        <td style="width:60px;">Total # of Consignments</td>
        <td style="width:40px;">Total Weight</td>
        <td style="width:60px;">Total Vol Weight</td>
        <td style="width:60px;">Total # of Packages</td>
        <td style="width:60px;">% Weight Utilization</td>
        <td style="width:60px;">% Vol Weight Utilization</td>
        <td style="width:50px;">Total Billable WT.</td>
      </tr>
    </table>
  </xsl:template>

  <xsl:template match="*" mode="lr">
    <table border="1">
      <tr style="font-size:8.5pt;">
        <td style="width:60px;word-break: break-all;"><xsl:value-of select='number'/></td>
        <td style="width:45px;word-break: break-all;"><xsl:value-of select='invoice-number'/></td>
        <td style="width:40px;word-break: break-all;"><xsl:value-of select='ref1'/></td>
        <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignor-company-name'/></td>
        <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignor-city'/></td>
        <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignee-facility-name'/></td>
        <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignee-city'/></td>
        <td style="width:50px;word-break: break-all;text-align: right;"><xsl:value-of select='weight-in-kgs'/></td>
        <td style="width:50px;word-break: break-all;text-align: right;">
          <xsl:value-of select='volumetric-weight-in-kgs'/>
        </td>
        <td style="width:30px;word-break: break-all;text-align: right;"><xsl:value-of select='number-of-packages'/></td>
        <td style="width:50px;word-break: break-all;text-align: right;"><xsl:value-of select='chargable-weight-in-kgs'/></td>
      </tr>
    </table>
  </xsl:template>

  <xsl:key name="groups" match="/manifest/sub-manifests/sub-manifest/lr" use="consignee-facility-name" />
  
  <!--<xsl:template match="/manifest/sub-manifests/sub-manifest">
    <xsl:apply-templates select="lr[generate-id() = generate-id(key('groups', consignee-facility-name)[1])]"/>
  </xsl:template>-->
  
  <xsl:template match="lr" mode="lr-summary">
    <!--<h1><xsl:value-of select="consignee-city"/></h1>-->
    <!--<xsl:apply-templates mode="lr-heading-summary" select="."/>-->
    <xsl:variable name="total-weight" select="sum(../lr/weight-in-kgs)"/>
    <table border="1">
      <xsl:for-each select="key('groups', consignee-facility-name)[1]">
        <tr style="font-size:8.5pt;">
          <td style="width:70px; word-break: break-all;"><xsl:value-of select="consignee-facility-name"/></td>
          <td style="width:60px; word-break: break-all; text-align: right;"><xsl:value-of select="count(key('groups', consignee-facility-name)/number)"/></td>

          <xsl:variable name="weight" select="sum(key('groups', consignee-facility-name)/weight-in-kgs)"/>
          <td style="width:40px; word-break: break-all; text-align: right;"><xsl:value-of select="$weight"/></td>
          
          <xsl:variable name="volumetric-weight" select="sum(key('groups', consignee-facility-name)/volumetric-weight-in-kgs)"/>
          <td style="width:60px; word-break: break-all; text-align: right;"><xsl:value-of select="$volumetric-weight"/></td>
          
          <td style="width:60px; word-break: break-all; text-align: right;"><xsl:value-of select="sum(key('groups', consignee-facility-name)/number-of-packages)"/></td>
          <td style="width:60px; word-break: break-all; text-align: right;"><xsl:value-of select="format-number(translate(number(($weight div $total-weight) * 100), 'aN', '0'), '#')"/>%</td>
          <td style="width:60px; word-break: break-all; text-align: right;"><xsl:value-of select="format-number(translate(number(($volumetric-weight div $total-weight) * 100), 'aN', '0'), '#')"/>%</td>
          <td style="width:50px; word-break: break-all; text-align: right;"><xsl:value-of select="sum(key('groups', consignee-facility-name)/chargable-weight-in-kgs)"/></td>
        </tr>
      </xsl:for-each>
    </table>

  </xsl:template>
  
  <xsl:template match="lr" mode="lr-summary-sub">

    <xsl:apply-templates mode="sub-manifest" select="../.">
      <xsl:with-param name="cityname" select="consignee-facility-code" />
    </xsl:apply-templates>
    <xsl:apply-templates mode="lr-heading" select="."/>

    
    <xsl:variable name="total-weight" select="sum(../lr/weight-in-kgs)"/>
    <table border="1">
      <xsl:for-each select="key('groups', consignee-facility-name)">
        <tr style="font-size:8.5pt;">
          <td style="width:60px;word-break: break-all;"><xsl:value-of select='number'/></td>
          <td style="width:45px;word-break: break-all;"><xsl:value-of select='invoice-number'/></td>
          <td style="width:40px;word-break: break-all;"><xsl:value-of select='ref1'/></td>
          <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignor-facility-name'/></td>
          <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignor-city'/></td>
          <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignee-facility-name'/></td>
          <td style="width:70px;word-break: break-all;"><xsl:value-of select='consignee-city'/></td>
          <td style="width:50px;word-break: break-all;text-align: right;"><xsl:value-of select='weight-in-kgs'/></td>
          <td style="width:50px;word-break: break-all;text-align: right;"><xsl:value-of select='volumetric-weight-in-kgs'/></td>
          <td style="width:30px;word-break: break-all;text-align: right;"><xsl:value-of select='number-of-packages'/></td>
          <td style="width:50px;word-break: break-all;text-align: right;"><xsl:value-of select='chargable-weight-in-kgs'/></td>
        </tr>
      </xsl:for-each>
    </table>
    <br />
    <!--<xsl:apply-templates mode="lr-heading-summary" select="."/>-->
    <xsl:apply-templates mode="lr-summary" select=".">
      <!--<xsl:with-param name="pos" select="position()"/>-->
    </xsl:apply-templates>
    <p style="page-break-before: always"/>
  </xsl:template>

</xsl:stylesheet>