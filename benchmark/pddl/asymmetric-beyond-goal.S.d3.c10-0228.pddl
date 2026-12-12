(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 3)
         (= (citythreat city2) 10)
         (= (citythreat city3) 1)
         (= (citythreat city4) 3)
         (= (citythreat city5) 5)
         (= (citythreat city6) 10)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 3086)
         (route city0 city1)
         (= (timeTerre city1 city0) 3086)
         (route city1 city0)
         (= (timeTerre city7 city1) 1120)
         (route city7 city1)
         (= (timeTerre city1 city7) 1120)
         (route city1 city7)
         (= (timeTerre city1 city2) 716)
         (route city1 city2)
         (= (timeTerre city1 city3) 788)
         (route city1 city3)
         (= (timeTerre city1 city4) 268)
         (route city1 city4)
         (= (timeTerre city1 city5) 1328)
         (route city1 city5)
         (= (timeTerre city1 city6) 223)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 3020)
         (route city0 city2)
         (= (timeTerre city2 city0) 3020)
         (route city2 city0)
         (= (timeTerre city7 city2) 1064)
         (route city7 city2)
         (= (timeTerre city2 city7) 1064)
         (route city2 city7)
         (= (timeTerre city2 city1) 716)
         (route city2 city1)
         (= (timeTerre city2 city3) 1343)
         (route city2 city3)
         (= (timeTerre city2 city4) 592)
         (route city2 city4)
         (= (timeTerre city2 city5) 882)
         (route city2 city5)
         (= (timeTerre city2 city6) 574)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 3817)
         (route city0 city3)
         (= (timeTerre city3 city0) 3817)
         (route city3 city0)
         (= (timeTerre city7 city3) 1896)
         (route city7 city3)
         (= (timeTerre city3 city7) 1896)
         (route city3 city7)
         (= (timeTerre city3 city1) 788)
         (route city3 city1)
         (= (timeTerre city3 city2) 1343)
         (route city3 city2)
         (= (timeTerre city3 city4) 760)
         (route city3 city4)
         (= (timeTerre city3 city5) 1525)
         (route city3 city5)
         (= (timeTerre city3 city6) 794)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 3266)
         (route city0 city4)
         (= (timeTerre city4 city0) 3266)
         (route city4 city0)
         (= (timeTerre city7 city4) 1272)
         (route city7 city4)
         (= (timeTerre city4 city7) 1272)
         (route city4 city7)
         (= (timeTerre city4 city1) 268)
         (route city4 city1)
         (= (timeTerre city4 city2) 592)
         (route city4 city2)
         (= (timeTerre city4 city3) 760)
         (route city4 city3)
         (= (timeTerre city4 city5) 1070)
         (route city4 city5)
         (= (timeTerre city4 city6) 60)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 3858)
         (route city0 city5)
         (= (timeTerre city5 city0) 3858)
         (route city5 city0)
         (= (timeTerre city7 city5) 1942)
         (route city7 city5)
         (= (timeTerre city5 city7) 1942)
         (route city5 city7)
         (= (timeTerre city5 city1) 1328)
         (route city5 city1)
         (= (timeTerre city5 city2) 882)
         (route city5 city2)
         (= (timeTerre city5 city3) 1525)
         (route city5 city3)
         (= (timeTerre city5 city4) 1070)
         (route city5 city4)
         (= (timeTerre city5 city6) 1106)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 3206)
         (route city0 city6)
         (= (timeTerre city6 city0) 3206)
         (route city6 city0)
         (= (timeTerre city7 city6) 1213)
         (route city7 city6)
         (= (timeTerre city6 city7) 1213)
         (route city6 city7)
         (= (timeTerre city6 city1) 223)
         (route city6 city1)
         (= (timeTerre city6 city2) 574)
         (route city6 city2)
         (= (timeTerre city6 city3) 794)
         (route city6 city3)
         (= (timeTerre city6 city4) 60)
         (route city6 city4)
         (= (timeTerre city6 city5) 1106)
         (route city6 city5)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city7)
         (at person2 city7)
         (at person3 city7)
         (at person4 city7)
         (at plane1 city7)
         (at plane2 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 3086 3020 3817 3266 3858 3206 
; Durations (C_G side) : 
; 1120 1064 1896 1272 1942 1213 
; Costs : 
; 3 10 1 3 5 10 
; Central flights : 
; 0 716 788 268 1328 223 
; 716 0 1343 592 882 574 
; 788 1343 0 760 1525 794 
; 268 592 760 0 1070 60 
; 1328 882 1525 1070 0 1106 
; 223 574 794 60 1106 0 