* *****************************************************************
* ARCHIVO: Taller2_Econometría_Avanzada
* AUTORES: Marlon Angulo Ramos // Carlos Agamez
* FECHA: 24/10/2025
* DESCRIPCIÓN: Primer ejercicio, Análisis BAC
* *****************************************************************

*******************************************************************************
* 							PRIMER EJERCICIO
*******************************************************************************

clear all
ssc install rdrobust
ssc install rddensity
net install lpdensity, from(https://raw.githubusercontent.com/nppackages/lpdensity/master/stata) replace
*******************************************************************************
* 						1.
*******************************************************************************
* Descargar la base directamente desde GitHub
copy "https://raw.githubusercontent.com/9marlon9/Taller-EcAv-2/master/Bases/hansen-dwi.dta" "hansen-dwi.dta", replace
* Abrir la base
use "hansen-dwi.dta", clear

* Usar el bac mínimo
gen bac_min = min(bac1, bac2)

* 1.1 Estadísticas descriptivas de la muestra
tabstat bac_min recidivism aged male white acc, stat(n mean sd min max) format(%9.2f) columns(statistics)

* 1.2 Disitribución variables binarias
tab recidivism
tab male  
tab white
tab acc

* 1.3 Histograma BAC 
histogram bac_min, width(0.005) start(0) frequency ///
    fcolor(gs8) lcolor(gray) ///
    ytitle("Frecuencia", size(3)) ///
    xtitle("BAC", size(3)) ///
    title("Histograma BAC", size(3.5)) ///
    ylabel(, labsize(2.5) nogrid format(%9.0f)) ///
    xlabel(, labsize(2.5)) ///
    graphregion(color(white)) plotregion(color(white)) ///
    lwidth(vthin) ///
     addplot(pci 0 0.08 8500 0.08, lcolor(black) lwidth(0.25)) ///
    legend(off)

graph display, name(Graph1, replace)
graph export "figura1_histograma_bac.pdf", replace


*******************************************************************************
* 				   		3. 
*******************************************************************************

* Crear bins para el gráfico (bin width = 0.002 tomado de Hansen)
gen bin_width = 0.002
gen bin = floor(bac_min / bin_width) * bin_width

* Calcular tasa de reincidencia por bin
egen bin_recidivism = mean(recidivism), by(bin)

* 3.1 Análisis exploratorio de la discontinuidad
scatter bin_recidivism bin if bac_min >= 0.03 & bac_min <= 0.13, ///
    msymbol(oh) mcolor(gs10) ///
    ytitle("Tasa de Reincidencia", size(3)) ///
    xtitle("BAC", size(3)) ///
    title("Tasa de Reincidencia por Nivel de BAC", size(3.5)) ///
    ylabel(, labsize(2.5) nogrid) ///
    xlabel(, labsize(2.5)) ///
    graphregion(color(white)) plotregion(color(white)) ///
    xline(0.08, lcolor(black) lwidth(0.25)) ///
    legend(off)

graph export "figura2_scatter_recidivism_bac.pdf", replace


* 3.2 Estimación visual con ajuste local lineal
local data_bw = 0.05    // Bandwidth para restringir datos
local poly_bw = 0.02    // Bandwidth para suavizado local (MUCHO más pequeño)

local left_bound = 0.08 - `data_bw'   // 0.03
local right_bound = 0.08 + `data_bw'  // 0.13

lpoly recidivism bac_min if bac_min >= `left_bound' & bac_min <= `right_bound', ///
    nograph gen(x0 y0) bw(`poly_bw')
    
lpoly recidivism bac_min if bac_min >= `left_bound' & bac_min < 0.08, ///
    nograph gen(x1 y1) bw(`poly_bw')
    
lpoly recidivism bac_min if bac_min >= 0.08 & bac_min <= `right_bound', ///
    nograph gen(x2 y2) bw(`poly_bw')

* Gráfico combinado
twoway (scatter bin_recidivism bin if bac_min >= `left_bound' & bac_min <= `right_bound', msymbol(oh) mcolor(gs10)) ///
       (line y1 x1, lcolor(black) lwidth(0.5)) ///
       (line y2 x2, lcolor(black) lwidth(0.5)), ///
    ytitle("Tasa de Reincidencia", size(3)) ///
    xtitle("BAC Mínimo", size(3)) ///
    title("Relación entre BAC y Reincidencia", size(3.5)) ///
    subtitle("Datos: BAC `left_bound'-`right_bound', Suavizado: bw=`poly_bw'", size(2.5)) ///
    ylabel(, labsize(2.5) nogrid) ///
    xlabel(`left_bound'(0.02)`right_bound', labsize(2.5)) ///
    graphregion(color(white)) plotregion(color(white)) ///
    xline(0.08, lcolor(black) lwidth(0.25)) ///
    xline(`left_bound' `right_bound', lcolor(gs12) lpattern(dash) lwidth(0.15)) ///
    legend(order(1 "Bins de 0.002" 2 "Ajuste local") size(2.5))

graph export "figura3_rd_plot_recidivism.pdf", replace


* 3.3 Zoom a la Vecindad del Umbral
local data_bw_zoom = 0.025    // Bandwidth para restringir datos (0.08 ± 0.025)
local poly_bw_zoom = 0.01     // Bandwidth para suavizado local (más pequeño para zoom)

local left_bound_zoom = 0.08 - `data_bw_zoom'   // 0.055
local right_bound_zoom = 0.08 + `data_bw_zoom'  // 0.105

* Ajuste local para el lado izquierdo
lpoly recidivism bac_min if bac_min >= `left_bound_zoom' & bac_min < 0.08, ///
    nograph gen(x4 y4) bw(`poly_bw_zoom')
    
* Ajuste local para el lado derecho  
lpoly recidivism bac_min if bac_min >= 0.08 & bac_min <= `right_bound_zoom', ///
    nograph gen(x5 y5) bw(`poly_bw_zoom')

* Gráfico de zoom con líneas y formato consistente
twoway (scatter bin_recidivism bin if bac_min >= `left_bound_zoom' & bac_min <= `right_bound_zoom', msymbol(oh) mcolor(gs10)) ///
       (line y4 x4, lcolor(black) lwidth(0.5)) ///
       (line y5 x5, lcolor(black) lwidth(0.5)), ///
    ytitle("Tasa de Reincidencia", size(3)) ///
    xtitle("BAC Mínimo", size(3)) ///
    title("Tasa de Reincidencia - Zoom al Umbral", size(3.5)) ///
    subtitle("Datos: BAC `left_bound_zoom'-`right_bound_zoom', Suavizado: bw=`poly_bw_zoom'", size(2.5)) ///
    ylabel(, labsize(2.5) nogrid) ///
    xlabel(`left_bound_zoom'(0.01)`right_bound_zoom', labsize(2.5)) ///
    graphregion(color(white)) plotregion(color(white)) ///
    xline(0.08, lcolor(black) lwidth(0.25)) ///
    xline(`left_bound_zoom' `right_bound_zoom', lcolor(gs12) lpattern(dash) lwidth(0.15)) ///
    legend(order(1 "Bins de 0.002" 2 "Ajuste local") size(2.5))

graph export "figura4_scatter_recidivism_zoom.pdf", replace

* Limpiar variables temporales
drop bin_width bin bin_recidivism x0 y0 x1 y1 x2 y2 x4 y4 x5 y5


*******************************************************************************
* 						4. 
*******************************************************************************

* a) Crear variable de tratamiento (DUI)
gen DUI = (bac_min >= 0.08)
* b) Crear variable de distancia al umbral (centrada)
gen bac_centered = bac_min - 0.08
* d) Crear interacción entre tratamiento y distancia
gen DUI_bac_interaction = DUI * bac_centered


*******************************************************************************
* 						5. 
*******************************************************************************

* 5.1 Especificación con polinomio de orden 1 (lineal)
reg recidivism DUI bac_centered DUI_bac_interaction if abs(bac_centered) <= 0.05, robust

* Guardar resultados
estimates store rd_linear

* 5.2 Especificación con polinomio de orden 2 (cuadrático)
gen bac_centered_sq = bac_centered^2
gen DUI_bac_sq_interaction = DUI * bac_centered_sq

reg recidivism DUI bac_centered bac_centered_sq DUI_bac_interaction DUI_bac_sq_interaction if abs(bac_centered) <= 0.05, robust

* Guardar resultados
estimates store rd_quadratic

* 5.3 Presentar resultados en tabla comparativa
esttab rd_linear rd_quadratic, ///
    b(%9.4f) se(%9.4f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2, fmt(%9.0f %9.3f)) ///
    title("Estimaciones RD sin Controles - Bandwidth 0.05") ///
    mtitle("Lineal" "Cuadrático") ///
    label varwidth(20)

* 5.4 Calcular efecto porcentual (semi-elasticidad)
* Efectos porcentuales usando la tasa base real del grupo de control:
estimates restore rd_linear
di "Efecto porcentual (lineal): " %5.2f ((_b[DUI]/0.1177)*100) "%"
estimates restore rd_quadratic
di "Efecto porcentual (cuadrático): " %5.2f ((_b[DUI]/0.1177)*100) "%"
* 5.5 Verificar número de observaciones en cada modelo
count if abs(bac_centered) <= 0.05 & e(sample)


*******************************************************************************
* 						6. 
*******************************************************************************

* 6.1 Especificación lineal con controles (edad, género, raza)
reg recidivism DUI bac_centered DUI_bac_interaction aged male white if abs(bac_centered) <= 0.05, robust

* Guardar resultados
estimates store rd_linear_controls

* 6.2 Especificación cuadrática con controles
reg recidivism DUI bac_centered bac_centered_sq DUI_bac_interaction DUI_bac_sq_interaction aged male white if abs(bac_centered) <= 0.05, robust

* Guardar resultados  
estimates store rd_quadratic_controls

* 6.3 Tabla comparativa: sin controles vs con controles
esttab rd_linear_controls rd_quadratic_controls, ///
    b(%9.4f) se(%9.4f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2, fmt(%9.0f %9.3f)) ///
    title("Estimaciones RD con Controles - Bandwidth 0.05") ///
    mtitle("Lineal" "Lineal+Controles" "Cuadrático" "Cuadrático+Controles") ///
    label varwidth(20)

* 6.4 Verificar número de observaciones con controles completos
count if abs(bac_centered) <= 0.05 & aged != . & male != . & white != .
di "Observaciones con controles completos: " r(N)

* 6.5 Efecto porcentual con controles
estimates restore rd_linear_controls
di "Efecto porcentual (lineal con controles): " %5.2f ((_b[DUI]/0.1177)*100) "%"

estimates restore rd_quadratic_controls  
di "Efecto porcentual (cuadrático con controles): " %5.2f ((_b[DUI]/0.1177)*100) "%"

* 6.6 Test de significancia conjunta de los controles
test aged male white
di "Test F de controles conjuntos: F = " r(F) ", p-value = " r(p)

* 6.7 Tabla más limpia solo mostrando efecto del tratamiento
esttab rd_linear rd_linear_controls using "tratamiento_controles.tex", ///
    keep(DUI) ///
    b(%9.4f) se(%9.4f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2, fmt(%9.0f %9.3f)) ///
    title("Efecto del Tratamiento - Con y Sin Controles") ///
    mtitle("Sin Controles" "Con Controles") ///
    label replace


*******************************************************************************
* 					7. 
*******************************************************************************

rddensity bac_min, c(0.08) plot

*******************************************************************************
* 			 		8. 
*******************************************************************************

* 8.1 Bandwidth óptimo - Calonico, Cattaneo y Titiunik (CCT)
rdrobust recidivism bac_min, c(0.08) kernel(triangular)

* Extraemos el valor directamente del e() si existe
cap scalar drop h_opt
cap confirm scalar e(h_l)
if !_rc {
    scalar h_opt = e(h_l)
}
else if c(rc) == 111 {
    * Algunas versiones usan e(h_l_opt)
    cap confirm scalar e(h_l_opt)
    if !_rc scalar h_opt = e(h_l_opt)
    else scalar h_opt = 0.022   // valor observado en la salida
}
di "Ancho de banda óptimo (CCT): " %6.3f h_opt

* 8.2 Estimaciones RD con diferentes bandwidths

* a) Bandwidth óptimo (CCT)
rdrobust recidivism bac_min, c(0.08) h(`=h_opt') kernel(triangular)

* b) Bandwidth fijo 0.05
rdrobust recidivism bac_min, c(0.08) h(0.05) kernel(triangular)

* c) Bandwidth fijo 0.025
rdrobust recidivism bac_min, c(0.08) h(0.025) kernel(triangular)


*******************************************************************************
* 				 	9. 
*******************************************************************************

preserve

local covars acc male aged white
local bw 0.05
local left_bound 0.03
local right_bound 0.13
local poly_bw 0.02

* Crear tabla temporal para guardar resultados
capture postutil clear
tempfile resultados_covars
postfile tabla str10 variable byte orden float coef se z pval using `resultados_covars', replace

* BLOQUE A: POLINOMIO LINEAL (p = 1)
foreach var of local covars {
    di as text "-------------------------------------------------------------"
    di as text "Variable: `var' — Polinomio lineal (p=1)"
    di as text "-------------------------------------------------------------"

    rdrobust `var' bac_min, c(0.08) h(`bw') kernel(triangular)
    matrix b = e(b)
    matrix V = e(V)
    scalar coef = b[1,1]
    scalar se_r = sqrt(V[1,1])
    scalar zstat = coef / se_r
    scalar pval = 2 * (1 - normal(abs(zstat)))
    post tabla ("`var'") (1) (coef) (se_r) (zstat) (pval)

    * Gráfico p=1
    gen bin_`var'_p1 = floor(bac_min/0.002)*0.002
    egen mean_`var'_p1 = mean(`var'), by(bin_`var'_p1)

    lpoly `var' bac_min if bac_min >= `left_bound' & bac_min < 0.08, ///
        nograph gen(xL_`var'_p1 yL_`var'_p1) bw(`poly_bw')
    lpoly `var' bac_min if bac_min >= 0.08 & bac_min <= `right_bound', ///
        nograph gen(xR_`var'_p1 yR_`var'_p1) bw(`poly_bw')

    twoway (scatter mean_`var'_p1 bin_`var'_p1 if inrange(bac_min, `left_bound', `right_bound'), ///
                    msymbol(oh) mcolor(gs10)) ///
           (line yL_`var'_p1 xL_`var'_p1, lcolor(black) lwidth(0.5)) ///
           (line yR_`var'_p1 xR_`var'_p1, lcolor(black) lwidth(0.5)), ///
        ytitle("Promedio `var'", size(3)) ///
        xtitle("BAC", size(3)) ///
        title("Continuidad local de `var' (p=1)", size(3.5)) ///
        subtitle("Ajuste lineal, BW = `poly_bw'", size(2.5)) ///
        ylabel(, labsize(2.5) nogrid) ///
        xlabel(`left_bound'(0.02)`right_bound', labsize(2.5)) ///
        xline(0.08, lcolor(black) lwidth(0.25)) ///
        graphregion(color(white)) plotregion(color(white)) legend(off)

    graph save fig_cont_`var'_p1.gph, replace
    drop bin_`var'_p1 mean_`var'_p1 xL_`var'_p1 yL_`var'_p1 xR_`var'_p1 yR_`var'_p1
}


* BLOQUE B: POLINOMIO CUADRÁTICO (p = 2)
foreach var of local covars {
    di as text "-------------------------------------------------------------"
    di as text "Variable: `var' — Polinomio cuadrático (p=2)"
    di as text "-------------------------------------------------------------"

    rdrobust `var' bac_min, c(0.08) h(`bw') kernel(triangular) p(2)
    matrix b2 = e(b)
    matrix V2 = e(V)
    scalar coef2 = b2[1,1]
    scalar se_r2 = sqrt(V2[1,1])
    scalar zstat2 = coef2 / se_r2
    scalar pval2 = 2 * (1 - normal(abs(zstat2)))
    post tabla ("`var'") (2) (coef2) (se_r2) (zstat2) (pval2)

    * Gráfico p=2
    gen bin_`var'_p2 = floor(bac_min/0.002)*0.002
    egen mean_`var'_p2 = mean(`var'), by(bin_`var'_p2)

    lpoly `var' bac_min if bac_min >= `left_bound' & bac_min < 0.08, ///
        nograph gen(xL_`var'_p2 yL_`var'_p2) bw(`poly_bw') degree(2)
    lpoly `var' bac_min if bac_min >= 0.08 & bac_min <= `right_bound', ///
        nograph gen(xR_`var'_p2 yR_`var'_p2) bw(`poly_bw') degree(2)

    twoway (scatter mean_`var'_p2 bin_`var'_p2 if inrange(bac_min, `left_bound', `right_bound'), ///
                    msymbol(oh) mcolor(gs10)) ///
           (line yL_`var'_p2 xL_`var'_p2, lcolor(black) lwidth(0.5)) ///
           (line yR_`var'_p2 xR_`var'_p2, lcolor(black) lwidth(0.5)), ///
        ytitle("Promedio `var'", size(3)) ///
        xtitle("BAC", size(3)) ///
        title("Continuidad local de `var' (p=2)", size(3.5)) ///
        subtitle("Ajuste cuadrático, BW = `poly_bw'", size(2.5)) ///
        ylabel(, labsize(2.5) nogrid) ///
        xlabel(`left_bound'(0.02)`right_bound', labsize(2.5)) ///
        xline(0.08, lcolor(black) lwidth(0.25)) ///
        graphregion(color(white)) plotregion(color(white)) legend(off)

    graph save fig_cont_`var'_p2.gph, replace
    drop bin_`var'_p2 mean_`var'_p2 xL_`var'_p2 yL_`var'_p2 xR_`var'_p2 yR_`var'_p2
}

postclose tabla

* COMBINAR LAS GRÁFICAS EN DOS FIGURAS 2x2
graph combine fig_cont_acc_p1.gph fig_cont_male_p1.gph fig_cont_aged_p1.gph fig_cont_white_p1.gph, ///
    col(2) row(2) imargin(4 4 4 4) ///
    title("Continuidad local de las covariables (Polinomio lineal)", size(4)) ///
    subtitle("BAC centrado en el umbral 0.08", size(3)) ///
    graphregion(color(white)) plotregion(color(white))
graph export "figura5_continuidad_local_p1.pdf", replace

graph combine fig_cont_acc_p2.gph fig_cont_male_p2.gph fig_cont_aged_p2.gph fig_cont_white_p2.gph, ///
    col(2) row(2) imargin(4 4 4 4) ///
    title("Continuidad local de las covariables (Polinomio cuadrático)", size(4)) ///
    subtitle("BAC centrado en el umbral 0.08", size(3)) ///
    graphregion(color(white)) plotregion(color(white))
graph export "figura6_continuidad_local_p2.pdf", replace

* Mostrar resultados
use `resultados_covars', clear
list, noobs abbreviate(16)

* Restaurar base original
restore

*******************************************************************************
* 				 	10. 
*******************************************************************************


* 1. Definir los puntos placebo
local cutoffs 0.07 0.09

* 2. Crear archivo temporal para guardar resultados
capture postutil clear
tempfile placebo_results
postfile tabla str5 cutoff float coef se z pval using `placebo_results', replace

* 3. Bucle sobre cada punto placebo
foreach c of local cutoffs {
    di as text "-------------------------------------------------------------"
    di as text "Umbral PLACEBO en BAC = `c'"
    di as text "-------------------------------------------------------------"
    
    * Estimar regresión discontinua en el punto placebo
    rdrobust recidivism bac_min, c(`c') h(0.05) kernel(triangular)
    
    * Extraer resultados
    matrix b = e(b)
    matrix V = e(V)
    scalar coef = b[1,1]
    scalar se_r = sqrt(V[1,1])
    scalar zstat = coef / se_r
    scalar pval = 2 * (1 - normal(abs(zstat)))
    
    * Guardar resultados
    post tabla ("`c'") (coef) (se_r) (zstat) (pval)
}

* 4. Cerrar tabla
postclose tabla

* 5. Mostrar resultados
use `placebo_results', clear
list, noobs abbreviate(16)

* 6. Graficar los coeficientes en los tres puntos (0.07, 0.08, 0.09)
* Nota: aquí agregamos también el efecto real en 0.08 para comparación

* Añadimos manualmente el verdadero umbral (usando resultados previos del punto 8)
append using `placebo_results'

* Generar variable numérica para graficar
gen cutoff_num = real(cutoff)

* Añadir el resultado real (del umbral 0.08)
replace cutoff_num = 0.08 if missing(cutoff_num)
replace coef = -0.01235 if cutoff_num == 0.08
replace se   = 0.0088 if cutoff_num == 0.08

* Intervalos de confianza
gen ci_upper = coef + 1.96*se
gen ci_lower = coef - 1.96*se

twoway (rcap ci_upper ci_lower cutoff_num, lcolor(gs8) lwidth(0.4)) ///
       (scatter coef cutoff_num, msymbol(oh) mcolor(gs10)), ///
       yline(0, lcolor(black) lwidth(0.25)) ///
       ytitle("Efecto RD estimado sobre reincidencia", size(3)) ///
       xtitle("Punto de corte (BAC)", size(3)) ///
       title("Tests Placebo de Discontinuidad", size(3.5)) ///
       subtitle("Comparación de efectos en BAC = 0.07, 0.08 y 0.09", size(2.5)) ///
       ylabel(, labsize(2.5) nogrid) ///
       xlabel(0.07(0.005)0.09, labsize(2.5)) ///
       graphregion(color(white)) plotregion(color(white)) ///
       legend(off)

graph export "figura7_placebo_tests.pdf", replace



*******************************************************************************
* 							SEGUNDO EJERCICIO
*******************************************************************************
clear all
set more off
ssc install ranktest
* Descargar la base directamente desde GitHub 
copy "https://raw.githubusercontent.com/9marlon9/Taller-EcAv-2/master/Bases/Lumeria1989.dta" "Lumeria1989.dta", replace

* Abrir la base
use "Lumeria1989.dta", clear

*******************************************************************************
* 				 	1. 
*******************************************************************************

tabstat Y D Z age female educ urban, ///
    stat(n mean sd min p25 p50 p75 max) ///
    columns(statistics) format(%9.2f)

*----------------------------------------------------*
* 1.1. Comparaciones entre regiones con y sin acceso a la señal
*----------------------------------------------------*
bysort Z: tabstat Y D age female educ urban, ///
    stat(mean sd n) columns(statistics) format(%9.2f)

*----------------------------------------------------*
* 1.1. Pruebas de diferencias de medias (t-test)
*----------------------------------------------------*
ttest Y, by(Z)
ttest D, by(Z)
ttest age, by(Z)
ttest female, by(Z)
ttest educ, by(Z)
ttest urban, by(Z)

*******************************************************************************
* 				 	4. 
*******************************************************************************

*--------------------------------------------------*
* 4.1 Primera etapa (LPM)       
*--------------------------------------------------*

* Controles canónicos
global X age female educ urban

* (i) SE robustos (White)
reg D Z $X, vce(robust)
estimates store FE1
display "Coef(Z) = " _b[Z]

* F de relevancia para Z (regresión lineal)
test Z   // reporta F y p-valor

* (ii) SE con clúster por región 
reg D Z $X, vce(cluster region)
estimates store FE1_cl

*obtener F de primera etapa desde ivreg2 (Kleibergen-Paap) en el 2SLS
capture ssc install ivreg2
ivreg2 Y (D = Z) $X, cluster(region) first
* -> Mira "Kleibergen-Paap rk Wald F statistic" (relevancia robusta a heterocedasticidad)

*------------------------------------------------*
*4.2 Comparar MCO vs IV (LATE)
*------------------------------------------------*

*------------------------------------------------*
* (i) MCO/OLS                  
*------------------------------------------------*

reg Y D $X, vce(robust)
estimates store OLS

*=============================*
* IV (2SLS)
*=============================*
ivregress 2sls Y (D = Z) $X, vce(robust)
estimates store IV


*******************************************************************************
* 							TERCER EJERCICIO
*******************************************************************************
clear all
set more off

* Descargar la base directamente desde GitHub (versión RAW)
copy "https://raw.githubusercontent.com/9marlon9/Taller-EcAv-2/master/Bases/estimation_sample.dta" "estimation_sample.dta", replace

* Abrir la base
use "estimation_sample.dta", clear

*******************************************************************************
* 					1. Descriptivas Variables Clave
*******************************************************************************
* Diferencia de medias para cada variable de resultado
ttest Nacimiento, by(Rechazo)
ttest Muerte, by(Rechazo) 
ttest Infeccion, by(Rechazo)

* O usando regresión simple
reg Nacimiento Rechazo, robust
reg Muerte Rechazo, robust
reg Infeccion Rechazo, robust


*******************************************************************************
* 					3. Descriptivas SISBEN
*******************************************************************************

clear all
set more off

* Descargar la base directamente desde GitHub (
copy "https://raw.githubusercontent.com/9marlon9/Taller-EcAv-2/master/Bases/sisben.dta" "sisben.dta", replace

* Abrir la base
use "sisben.dta", clear


* Para la columna (1): Viven en Medellín (todos)
sum age_census no_educ prim_educ sec_educ bach_educ sup_educ sisben_score n_household any_children

* Para la columna (2): Cualquier tutela
sum age_census no_educ prim_educ sec_educ bach_educ sup_educ sisben_score n_household any_children if tutela == 1

* Para la columna (3): Tutela acceso IVE  
sum age_census no_educ prim_educ sec_educ bach_educ sup_educ sisben_score n_household any_children if tutela_ive == 1

* Observaciones para cada grupo:
count if tutela == 1
count if tutela_ive == 1


*******************************************************************************
* 					4. Descriptivas Variables Clave
*******************************************************************************
clear all
set more off

* Descargar la base directamente desde GitHub (versión RAW)
copy "https://raw.githubusercontent.com/9marlon9/Taller-EcAv-2/master/Bases/casos_tutelas.dta" "casos_tutelas.dta", replace

* Abrir la base
use "casos_tutelas.dta", clear


* Filtrar solo tutelas de acceso a IVE
keep if tutela_ive == 1

preserve
* Calcular la tasa de rechazo por juez
collapse (mean) tasa_rechazo = rechazo, by(id_juez woman_judge)

* Histograma comparativo (estilo académico)
histogram tasa_rechazo if woman_judge == 0, ///
    color(gs10%70) width(0.05) ///
    addplot(histogram tasa_rechazo if woman_judge == 1, ///
        color(gs6%70) width(0.05)) ///
    legend(order(1 "Jueces hombres" 2 "Juezas mujeres") ///
        size(2.5) region(lcolor(white))) ///
    ytitle("Densidad", size(3)) ///
    xtitle("Tasa de rechazo de tutelas IVE", size(3)) ///
    title("Distribución empírica de la tasa de rechazo por género del juez", size(3.5)) ///
    ylabel(, labsize(2.5) nogrid) ///
    xlabel(, labsize(2.5)) ///
    graphregion(color(white)) plotregion(color(white))


graph export "figura8_hist_rechazo_jueces.pdf", replace

restore


* Filtrar solo tutelas de acceso a IVE
keep if tutela_ive == 1

* Regresión solo con tutelas IVE
logit rechazo woman_judge, robust
margins, dydx(woman_judge)

* Regresión lineal solo con tutelas IVE
reg rechazo woman_judge, robust

* Ver número de observaciones
count


*******************************************************************************
* 	5. Metodología econométrica para refutar el argumento de "judge leniency"
*******************************************************************************

use "casos_tutelas.dta", replace

* 1. Verificar datos disponibles
tab tutela_ive
tab woman_judge tutela_ive

* 2. Modelo con efectos fijos por juzgado usando areg
areg rechazo i.woman_judge##i.tutela_ive, absorb(id_oficina) cluster(id_oficina)

* 3. Efectos marginales para comparar por tipo de tutela
margins, dydx(woman_judge) over(tutela_ive)

* 4. Guardar resultados
estimates store modelo_fe

* 5. Comparar con modelo sin efectos fijos
logit rechazo i.woman_judge##i.tutela_ive, robust
margins, dydx(woman_judge) over(tutela_ive)
estimates store modelo_logit

* 6. Resumen de tasas de rechazo por grupo
table woman_judge tutela_ive, statistic(mean rechazo)

* 7. Número de juzgados únicos
codebook id_oficina


*******************************************************************************
* 					8. Estimación IV (MC2E)
*******************************************************************************
clear all
set more off

* Descargar la base directamente desde GitHub (versión RAW)
copy "https://raw.githubusercontent.com/9marlon9/Taller-EcAv-2/master/Bases/estimation_sample.dta" "estimation_sample.dta", replace

* Abrir la base
use "estimation_sample.dta", clear

* 2) Medias de outcomes en NO rechazadas (para la tabla del enunciado)
foreach y of varlist Nacimiento Muerte Infeccion {
    quietly summarize `y' if Rechazo_IVE==0
    di as txt "Media de `y' (Rechazo_IVE==0): " as res %6.3f r(mean)
}

* 3) Primera etapa: relevancia del instrumento
reg Rechazo_IVE Female_Judge i.oficina i.time, vce(cluster id_juez)
* F de exclusión del instrumento (Female_Judge)
test Female_Judge
scalar F_first = r(F)
scalar b_first = _b[Female_Judge]
di as txt "Coef. Female_Judge (1ra etapa): " as res %6.4f b_first
di as txt "F-stat de exclusión (1ra etapa): " as res %6.3f F_first

* 4) 2SLS (MC2E) con FE y clustering por juez para los tres outcomes
* Efectos fijos
global FE i.oficina i.time

* Nacimiento
ivregress 2sls Nacimiento $FE (Rechazo_IVE = Female_Judge), vce(cluster id_juez)
estimates store nacim

* Muerte
ivregress 2sls Muerte $FE (Rechazo_IVE = Female_Judge), vce(cluster id_juez)
estimates store muerte

* Infección
ivregress 2sls Infeccion $FE (Rechazo_IVE = Female_Judge), vce(cluster id_juez)
estimates store infecc


* 5) (Opcional) Forma reducida para intuición de Wald (con FE + cluster)
reg Muerte Female_Judge $FE, vce(cluster id_juez)
reg Rechazo_IVE Female_Judge $FE, vce(cluster id_juez)

* 6) Exportar tabla con las tres segundas etapas (mantener solo el coef. de Rechazo_IVE)
capture which esttab
if _rc {
    ssc install estout, replace
}
esttab nacim muerte infecc using "tabla_IV_p8.rtf", ///
    replace se star(* 0.10 ** 0.05 *** 0.01) ///
    b(%9.4f) se(%9.4f) ///
    title("Efecto del rechazo sobre Nacimiento, Muerte e Infección (IV 2SLS)") ///
    mtitles("Nacimiento" "Muerte" "Infección") ///
    keep(Rechazo_IVE) ///
    stats(N, labels("Obs")) ///
    addnotes("Errores estándar agrupados por juez (id_juez).", ///
             "Instrumento: Female_Judge (1=jueza).", ///
             "Controles: efectos fijos de oficina y periodo (i.oficina, i.time).")

* 7) Coefplot conjunto con IC 95%
capture which coefplot
if _rc {
    ssc install coefplot, replace
}
coefplot nacim muerte infecc, ///
    keep(Rechazo_IVE) ///
    coeflabels(nacim = "Nacimiento" ///
               muerte = "Muerte" ///
               infecc = "Infección") ///
    xline(0, lpattern(dash) lcolor(gs8)) ///
    ciopts(recast(rcap) lcolor(black)) ///
    ylabel(, angle(0)) ///
    xtitle("Coeficiente IV (95% IC)") ///
    ytitle("") ///
    title("Efecto de Rechazo_IVE sobre cada outcome (IV 2SLS)") ///
    legend(off)
graph export "figura9_coefplot_IV.pdf", replace

