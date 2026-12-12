(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 965)
         (= (citythreat city2) 0)
         (= (citythreat city3) 895)
         (= (citythreat city4) 977)
         (= (citythreat city5) 990)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1088)
         (route city0 city1)
         (= (timeTerre city1 city0) 1088)
         (route city1 city0)
         (= (timeTerre city6 city1) 2341)
         (route city6 city1)
         (= (timeTerre city1 city6) 2341)
         (route city1 city6)
         (= (timeTerre city1 city2) 2032)
         (route city1 city2)
         (= (timeTerre city1 city3) 1817)
         (route city1 city3)
         (= (timeTerre city1 city4) 1274)
         (route city1 city4)
         (= (timeTerre city1 city5) 646)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 2041)
         (route city0 city2)
         (= (timeTerre city2 city0) 2041)
         (route city2 city0)
         (= (timeTerre city6 city2) 1606)
         (route city6 city2)
         (= (timeTerre city2 city6) 1606)
         (route city2 city6)
         (= (timeTerre city2 city1) 2032)
         (route city2 city1)
         (= (timeTerre city2 city3) 216)
         (route city2 city3)
         (= (timeTerre city2 city4) 1412)
         (route city2 city4)
         (= (timeTerre city2 city5) 1389)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 1869)
         (route city0 city3)
         (= (timeTerre city3 city0) 1869)
         (route city3 city0)
         (= (timeTerre city6 city3) 1563)
         (route city6 city3)
         (= (timeTerre city3 city6) 1563)
         (route city3 city6)
         (= (timeTerre city3 city1) 1817)
         (route city3 city1)
         (= (timeTerre city3 city2) 216)
         (route city3 city2)
         (= (timeTerre city3 city4) 1238)
         (route city3 city4)
         (= (timeTerre city3 city5) 1173)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 2031)
         (route city0 city4)
         (= (timeTerre city4 city0) 2031)
         (route city4 city0)
         (= (timeTerre city6 city4) 1067)
         (route city6 city4)
         (= (timeTerre city4 city6) 1067)
         (route city4 city6)
         (= (timeTerre city4 city1) 1274)
         (route city4 city1)
         (= (timeTerre city4 city2) 1412)
         (route city4 city2)
         (= (timeTerre city4 city3) 1238)
         (route city4 city3)
         (= (timeTerre city4 city5) 874)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1157)
         (route city0 city5)
         (= (timeTerre city5 city0) 1157)
         (route city5 city0)
         (= (timeTerre city6 city5) 1875)
         (route city6 city5)
         (= (timeTerre city5 city6) 1875)
         (route city5 city6)
         (= (timeTerre city5 city1) 646)
         (route city5 city1)
         (= (timeTerre city5 city2) 1389)
         (route city5 city2)
         (= (timeTerre city5 city3) 1173)
         (route city5 city3)
         (= (timeTerre city5 city4) 874)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1088 2041 1869 2031 1157 
; Durations (C_G side) : 
; 2341 1606 1563 1067 1875 
; Costs : 
; 965 0 895 977 990 
; Central flights : 
; 0 2032 1817 1274 646 
; 2032 0 216 1412 1389 
; 1817 216 0 1238 1173 
; 1274 1412 1238 0 874 
; 646 1389 1173 874 0 