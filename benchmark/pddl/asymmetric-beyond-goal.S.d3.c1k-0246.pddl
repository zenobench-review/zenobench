(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 155)
         (= (citythreat city2) 205)
         (= (citythreat city3) 680)
         (= (citythreat city4) 672)
         (= (citythreat city5) 674)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 3901)
         (route city0 city1)
         (= (timeTerre city1 city0) 3901)
         (route city1 city0)
         (= (timeTerre city6 city1) 1943)
         (route city6 city1)
         (= (timeTerre city1 city6) 1943)
         (route city1 city6)
         (= (timeTerre city1 city2) 1135)
         (route city1 city2)
         (= (timeTerre city1 city3) 1347)
         (route city1 city3)
         (= (timeTerre city1 city4) 595)
         (route city1 city4)
         (= (timeTerre city1 city5) 1076)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 3249)
         (route city0 city2)
         (= (timeTerre city2 city0) 3249)
         (route city2 city0)
         (= (timeTerre city6 city2) 1285)
         (route city6 city2)
         (= (timeTerre city2 city6) 1285)
         (route city2 city6)
         (= (timeTerre city2 city1) 1135)
         (route city2 city1)
         (= (timeTerre city2 city3) 611)
         (route city2 city3)
         (= (timeTerre city2 city4) 1005)
         (route city2 city4)
         (= (timeTerre city2 city5) 80)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 3774)
         (route city0 city3)
         (= (timeTerre city3 city0) 3774)
         (route city3 city0)
         (= (timeTerre city6 city3) 1862)
         (route city6 city3)
         (= (timeTerre city3 city6) 1862)
         (route city3 city6)
         (= (timeTerre city3 city1) 1347)
         (route city3 city1)
         (= (timeTerre city3 city2) 611)
         (route city3 city2)
         (= (timeTerre city3 city4) 1462)
         (route city3 city4)
         (= (timeTerre city3 city5) 570)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 3327)
         (route city0 city4)
         (= (timeTerre city4 city0) 3327)
         (route city4 city0)
         (= (timeTerre city6 city4) 1413)
         (route city6 city4)
         (= (timeTerre city4 city6) 1413)
         (route city4 city6)
         (= (timeTerre city4 city1) 595)
         (route city4 city1)
         (= (timeTerre city4 city2) 1005)
         (route city4 city2)
         (= (timeTerre city4 city3) 1462)
         (route city4 city3)
         (= (timeTerre city4 city5) 984)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 3324)
         (route city0 city5)
         (= (timeTerre city5 city0) 3324)
         (route city5 city0)
         (= (timeTerre city6 city5) 1353)
         (route city6 city5)
         (= (timeTerre city5 city6) 1353)
         (route city5 city6)
         (= (timeTerre city5 city1) 1076)
         (route city5 city1)
         (= (timeTerre city5 city2) 80)
         (route city5 city2)
         (= (timeTerre city5 city3) 570)
         (route city5 city3)
         (= (timeTerre city5 city4) 984)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 3901 3249 3774 3327 3324 
; Durations (C_G side) : 
; 1943 1285 1862 1413 1353 
; Costs : 
; 155 205 680 672 674 
; Central flights : 
; 0 1135 1347 595 1076 
; 1135 0 611 1005 80 
; 1347 611 0 1462 570 
; 595 1005 1462 0 984 
; 1076 80 570 984 0 